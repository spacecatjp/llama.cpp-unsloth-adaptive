"""Build from the repository root on a clean hosted runner."""
import os
import platform
import re
import shutil
import subprocess
import tarfile
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
tag = os.environ["GITHUB_REF_NAME"]
if not re.fullmatch(r"v\d+\.\d+\.\d+-adaptive-mtp", tag):
    raise ValueError(tag)
version = tag.split("-")[0]
system = platform.system()
cuda = sys.argv[1:] == ["--sm120"]
if sys.argv[1:] and (not cuda or system != "Linux"):
    raise ValueError("Only Linux supports --sm120")
windows = system == "Windows"
metal = system == "Darwin"
target = {"Windows": "windows-x64-cuda13", "Linux": "ubuntu-24.04-x64-cpu",
          "Darwin": "macos-arm64-metal"}[system]
if cuda:
    target = "ubuntu-24.04-x64-cuda13-sm120"
if platform.machine().lower() not in (["arm64"] if metal else ["amd64", "x86_64"]):
    raise RuntimeError(platform.machine())

def run(*args, **kwargs):
    subprocess.run(args, check=True, **kwargs)

test = "tests/test-server-mtp-depth.cpp"
if windows:
    run("cl", "/nologo", "/EHsc", "/std:c++17", test, "/Fe:depth.exe")
    run("./depth.exe")
else:
    run("c++", "-std=c++17", test, "-o", "depth")
    run("./depth")

flags = ["-DCMAKE_BUILD_TYPE=Release", "-DGGML_NATIVE=OFF", "-DGGML_CUDA=ON" if cuda else "-DGGML_CUDA=OFF",
         "-DLLAMA_BUILD_TESTS=OFF", "-DLLAMA_BUILD_EXAMPLES=OFF",
         "-DLLAMA_BUILD_UI=OFF", "-DLLAMA_OPENSSL=OFF", "-DGGML_CCACHE=OFF"]
if cuda:
    flags += ["-DCMAKE_CUDA_ARCHITECTURES=120-real", "-DGGML_CUDA_GRAPHS=ON"]
if not metal:
    flags += ["-DGGML_AVX2=ON", "-DGGML_FMA=ON", "-DGGML_F16C=ON"]
if windows:
    flags += ["-G", "Ninja", "-DGGML_BACKEND_DL=ON", "-DBUILD_SHARED_LIBS=ON",
              "-DCMAKE_TRY_COMPILE_CONFIGURATION=Release",
              "-DCMAKE_MSVC_DEBUG_INFORMATION_FORMAT=Embedded"]
else:
    flags += ["-DBUILD_SHARED_LIBS=OFF"]
if metal:
    flags += ["-DGGML_METAL=ON", "-DGGML_METAL_EMBED_LIBRARY=ON", "-DGGML_OPENMP=OFF"]
run("cmake", "-S", ".", "-B", "build", *flags)
run("cmake", "--build", "build", "--target", "llama-server", "--parallel", "6" if cuda else "3")

out = Path(f"llama-server-adaptive-mtp-{version}-{target}")
out.mkdir()
binary = Path("build/bin")
exe = "llama-server.exe" if windows else "llama-server"
shutil.copy2(binary / exe, out)
shutil.copy2(here / "example.json", out)
if windows:
    for dll in ["ggml-base", "ggml-cpu", "ggml", "llama-common", "llama-server-impl", "llama", "mtmd"]:
        shutil.copy2(binary / (dll + ".dll"), out)
    for script in here.glob("*.cmd"):
        (out / script.name).write_bytes(script.read_text(encoding="utf8").replace("\n", "\r\n").encode())
    guide = (here / "windows.txt").read_text(encoding="utf-8-sig")
else:
    for script in here.glob("*.sh"):
        dest = out / script.name
        data = script.read_text(encoding="utf8")
        if cuda and script.name == "start-adaptive.sh":
            data = data.replace("layers=0\n", "layers=-1\n")
        dest.write_bytes(data.encode())
        dest.chmod(0o755)
        run("bash", "-n", dest)
    guide = """Extract the archive, then run ./start-adaptive.sh /path/to/first.gguf
Keep all shards together. In another terminal run ./test-adaptive.sh from this folder.
Local API only: http://127.0.0.1:18993/v1 (adaptive-mtp). Ctrl+C stops the server.
Experimental unsigned build. No model included. Use Qwen4 with MTP.
"""
if cuda:
    guide += "Requires NVIDIA sm_120a, CUDA 13.3 runtime, cuBLAS 13, libgomp1. Check ./llama-server --list-devices for CUDA0.\n"
    run(str((out / exe).resolve()), "--list-devices", cwd=out)
run(str((out / exe).resolve()), "--version", cwd=out)
source = "https://github.com/spacecatjp/llama.cpp-unsloth-adaptive/tree/" + os.environ["GITHUB_SHA"]
(out / "README.txt").write_text(f"Adaptive MTP {version} | {target}\n{guide}\n"
    "Based on Unsloth b13729-mix-2232914, modified by spacecatjp for Adaptive MTP.\n"
    "GNU AGPL v3. No warranty. See LICENSE and licenses/.\n"
    f"Corresponding source: {source}\nBuild: {source}/scripts/adaptive/build.py\n", encoding="utf-8-sig")
shutil.copy2("LICENSE", out)
shutil.copytree("licenses", out / "licenses")
for f in Path("vendor").rglob("LICENSE*"):
    if f.is_file():
        dst = out / "licenses" / f
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(f, dst)
for name, lines in [("miniaudio/miniaudio.h", slice(-44, None)), ("sheredom/subprocess.h", slice(None, 34))]:
    data = (Path("vendor") / name).read_text(encoding="utf8").splitlines()[lines]
    (out / "licenses" / (name.split("/")[0] + ".txt")).write_text("\n".join(data), encoding="utf8")
Path("dist").mkdir()
if windows:
    shutil.make_archive("dist/" + out.name, "zip", ".", out.name)
else:
    with tarfile.open("dist/" + out.name + ".tar.gz", "w:gz") as archive:
        archive.add(out)
