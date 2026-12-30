# Adaptive MTP releases

From the feature branch, push a new tag matching `vMAJOR.MINOR.PATCH-adaptive-mtp`.
The release workflow builds and tests Windows x64, Ubuntu 24.04 x64 CPU
and Apple Silicon (macOS 26 runner, deployment target 15.0). All three jobs
must succeed before publishing the archives and SHA256SUMS.txt.
The Windows launcher obtains pinned GPU dependencies separately.

## Extra RTX 50 series build on Ubuntu 24.04 or WSL2

Use a clean checkout of the release tag on Linux, with CUDA Toolkit 13.3,
GCC, CMake, Python 3, make, Git and a compatible NVIDIA driver.
For WSL2 the GPU driver comes from Windows. Run from the source root.

```bash
export PATH=/usr/local/cuda/bin:$PATH
export GITHUB_REF_NAME="$(git describe --tags --exact-match HEAD)"
export GITHUB_SHA="$(git rev-parse HEAD)"
python3 scripts/adaptive/build.py --sm120
cd dist
sha256sum *-cuda13-sm120.tar.gz > "llama-server-adaptive-mtp-${GITHUB_REF_NAME%-adaptive-mtp}-ubuntu-24.04-x64-cuda13-sm120.tar.gz.sha256"
```

Extract into a fresh folder. Check for CUDA0 with `./llama-server --list-devices`,
then run `./start-adaptive.sh /path/to/first.gguf` and `./test-adaptive.sh`
in separate terminals. Check the server log for prose and code switches.
Upload the CUDA archive and its checksum to the matching release after testing.
The local CUDA build is separate from the three hosted jobs.
