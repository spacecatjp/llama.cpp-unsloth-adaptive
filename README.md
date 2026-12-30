# llama.cpp · Adaptive MTP for prose and code

This experimental fork of [Unsloth llama.cpp](https://github.com/unslothai/llama.cpp/releases/tag/b13729-mix-2232914) changes how far the model drafts ahead **within a single response**. On an RTX 5090, Japanese prose reached **320.2 tok/s** and all five code tasks stayed above **500 tok/s**. [日本語の説明](#日本語での使い方) · [Benchmark details](docs/adaptive-mtp/README.md)

## Enable adaptive drafting

Build `llama-server` from this branch. For a CUDA build with the CUDA Toolkit installed, run these commands from the repository root in Bash.

~~~bash
cmake -S . -B build -DGGML_CUDA=ON -DCMAKE_BUILD_TYPE=Release
cmake --build build --config Release --target llama-server --parallel
~~~

Set `MODEL` to the first GGUF shard of an MTP-capable model. For multi-configuration generators, set `SERVER` to the executable under `build/bin/Release`.

~~~bash
MODEL="/path/to/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf"
SERVER="./build/bin/llama-server"
LLAMA_MTP_ADAPTIVE_DEPTH=1 "$SERVER" -m "$MODEL" \
  --host 127.0.0.1 --port 8080 --parallel 1 \
  --spec-type draft-mtp --spec-draft-n-max 3 \
  --spec-draft-sampling probabilistic --spec-draft-n-ubatch 512
~~~

The feature is **off by default**. Set `LLAMA_MTP_ADAPTIVE_DEPTH=0` or leave it unset to use the usual server behavior. The example above enables the feature. The [benchmark configuration](docs/adaptive-mtp/README.md) includes the other settings used for the measurements.

- **Prose** starts with a one-token draft limit, regardless of the prompt language.
- **Code** uses the configured ceiling (three above). The server inspects committed output per slot. A Markdown code fence switches to code mode. Closing the fence returns to prose. In the log, `cap=-1` means the classifier imposes no additional limit.
- **Limitations** — This heuristic recognizes common unfenced source prefixes such as `#include` and `import`. It can miss code or interpret fenced prose as code. A raw code match can persist for the rest of the response. The feature targets ordinary MTP generation with no other speculative method active. Tree drafting and replay bypass it.

## Generation speed on Qwen4-35B-A3B

All three settings used the **same custom build**. Values are median output tokens per second over three runs per task, excluding prompt processing. The last column compares adaptive mode with fixed depth 3.

| Task / 課題 | Fixed 3 | Fixed 1 | Adaptive / 自動 | vs. fixed 3 |
|---|---:|---:|---:|---:|
| Japanese / 日本語 | 278.4 | 319.8 | **320.2** | +15.0% |
| English / 英語 | 357.1 | 357.4 | **360.0** | +0.8% |
| Chinese / 中国語 | 304.3 | 323.8 | **318.6** | +4.7% |
| Korean / 韓国語 | 284.2 | 322.6 | **318.8** | +12.2% |
| Python | 533.7 | 397.3 | **524.8** | -1.7% |
| JavaScript | 563.5 | 398.3 | **561.8** | -0.3% |
| C++ | 524.6 | 396.9 | **520.5** | -0.8% |
| Rust | 546.4 | 401.6 | **537.5** | -1.6% |
| SQL | 519.3 | 390.9 | **518.0** | -0.3% |

Windows, RTX 5090 32 GB, Ryzen 7 9800X3D, Qwen4-35B-A3B Dynamic 3.5 UD-Q4_K_XL, thinking off, temperature 0, 1,024 output tokens. Each task used one prompt. Small differences may reflect run-to-run variation. All 27 adaptive responses matched their corresponding fixed-depth outputs (1 for prose, 3 for code). This test measured speed only. [English chart](docs/adaptive-mtp/results-en.svg) · [日本語グラフ](docs/adaptive-mtp/results-ja.svg)

## 日本語での使い方

このブランチからビルドした `llama-server` で、上記の起動例のように `LLAMA_MTP_ADAPTIVE_DEPTH=1` と `--spec-type draft-mtp --spec-draft-n-max 3` を指定します。未指定または `0` で自動切り替えを無効にできます。

入力の言語にかかわらず、生成した文章を見て先読みの長さを決めます。日本語でPythonの実装を頼んだ場合も、説明では最大1、コードブロックでは最大3、続く説明では最大1に戻ります。記号や行頭のキーワードを使った簡易判定のため、コードの囲みがない場合や、文章をコードブロックで囲んだ場合には誤判定することがあります。

今回の日本語の解説では、最大3固定の278.4 tok/sから自動設定の320.2 tok/sへ15.0%向上しました。コード5課題は最大3固定に比べて0.3〜1.7%低下しました。各課題は質問文1種類で、正答率やコードの動作は評価していません。

---

# llama.cpp

![llama.cpp](https://raw.githubusercontent.com/ggml-org/llama-brand/refs/heads/master/logo/svg/cover/llama-cpp/cover-llama-cpp-dark.svg)

<div align="center">

<b>LLM inference in C/C++</b>

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Release](https://img.shields.io/github/v/release/ggml-org/llama.cpp?color=brightgreen)](https://github.com/ggml-org/llama.cpp/releases?q=tag:v1)
[![Nightly](https://img.shields.io/github/v/release/ggml-org/llama.cpp?label=nightly&filter=b*&color=orange)](https://github.com/ggml-org/llama.cpp/releases?q=b)
[![Server](https://img.shields.io/github/actions/workflow/status/ggml-org/llama.cpp/server.yml?label=Server)](https://github.com/ggml-org/llama.cpp/actions/workflows/server.yml)
[![Docker](https://img.shields.io/github/actions/workflow/status/ggml-org/llama.cpp/docker.yml?label=Docker)](https://github.com/ggml-org/llama.cpp/actions/workflows/docker.yml)
[![Winget](https://img.shields.io/github/actions/workflow/status/ggml-org/llama.cpp/winget.yml?label=Winget)](https://github.com/ggml-org/llama.cpp/actions/workflows/winget.yml)

[v1.0.0](https://huggingface.co/blog/ggml-org/llama-cpp-v1) / [ggml](https://github.com/ggml-org/ggml) / [ops](https://github.com/ggml-org/llama.cpp/blob/master/docs/ops.md) / [maintainer PRs](https://github.com/ggml-org/llama.cpp/pulls?q=is%3Apr%20is%3Aopen%20draft%3AFalse%20(author%3Asanmai%20OR%20author%3Argerganov%20OR%20author%3AKitaitiMakoto%20OR%20author%3Adanbev%20OR%20author%3Aaldehir%20OR%20author%3Amax-krasnyansky%20OR%20author%3ACISC%20OR%20author%3Aggerganov%20OR%20author%3Aam17an%20OR%20author%3Ajhen0409%20OR%20author%3Abartowski1182%20OR%20author%3Anikwen%20OR%20author%3Ahipudding%20OR%20author%3Aravi9%20OR%20author%3AServeurpersoCom%20OR%20author%3Athelittlefireman%20OR%20author%3Apwilkin%20OR%20author%3Areeselevine%20OR%20author%3Angxson%20OR%20author%3Ajeffbolznv%20OR%20author%3Amarty1885%20OR%20author%3A0cc4m%20OR%20author%3ATitaniumtown%20OR%20author%3Aangt%20OR%20author%3AIMbackK%20OR%20author%3Aarthw%20OR%20author%3AJohannesGaessler%20OR%20author%3AORippler%20OR%20author%3Aruixiang63%20OR%20author%3Axctan%20OR%20author%3AmasterFoad%20OR%20author%3Aallozaur%20OR%20author%3AAndreas-Krebbel%20OR%20author%3Ayomaytk%20OR%20author%3Aaendk%20OR%20author%3Awine99%20OR%20author%3Agaugarg-nv%20OR%20author%3Ataronaeo%20OR%20author%3Aforforever73%20OR%20author%3Achaxu01%20OR%20author%3Alhez%20OR%20author%3AAlekseiNikiforovIBM%20OR%20author%3Anetrunnereve%20OR%20author%3Afairydreaming%20OR%20author%3Aynankani%20OR%20author%3Aanujj%20OR%20author%3AAaronStGeorge%20OR%20author%3Aanavp-nvidia%20OR%20author%3AGeramy%20OR%20author%3Atboinovski1%20OR%20author%3Awanghqc)%20sort%3Aupdated-desc) / [dev stats](https://github.com/ggml-org/llama.cpp-dev) / [lib llama API](https://github.com/ggml-org/llama.cpp/issues/9289) / [llama-server REST API](https://github.com/ggml-org/llama.cpp/issues/9291)

</div>

## Description

The main goal of `llama.cpp` is to enable LLM (and MLLM) inference with minimal setup and state-of-the-art performance on a wide range of hardware - locally and in the cloud.

The `llama.cpp` project is built on top of the [ggml](https://github.com/ggml-org/ggml) library.

## Quick start

A few options to get `llama.cpp` installed on your machine:

```bash
# curl
curl -LsSf https://llama.app/install.sh | sh

# powershell
irm https://llama.app/install.ps1 | iex
```

- Visit https://llama.app and follow the instructions
- Run with Docker - see our [Docker documentation](docs/docker.md)
- Download pre-built binaries from the [releases page](https://github.com/ggml-org/llama.cpp/releases)
- Build from source by cloning this repository - check out [our build guide](docs/build.md)

Once installed:

```sh
# Download and run a model directly from Hugging Face
llama cli -hf ggml-org/Qwen3.5-0.8B-GGUF

# Launch OpenAI-compatible API server
llama serve -hf ggml-org/Qwen3.5-0.8B-GGUF
```

<table align="center">
    <tr>
        <td align="center" width=50%>
            <img width="1310" height="888" alt="VLM session with `llama cli`" src="https://github.com/user-attachments/assets/88726b48-1713-48aa-a525-95a02e78afc4" />
            <i>VLM session with <b>llama cli</b></i>
        </td>
        <td align="center">
            <img width="1392" height="958" alt="Llama Chat, the built-in chat app, against `llama serve` running Qwen 3.6" src="https://github.com/user-attachments/assets/b402f972-2e32-4def-8771-8d849f08cf2e" />
            <i>Llama Chat, the built-in chat app, against <b>llama serve</b></i>
        </td>
    </tr>
<table>

## Documentation

#### Tools

- [cli](tools/cli/README.md)
- [completion](tools/completion/README.md)
- [server](tools/server/README.md)
- [Text-to-speech (TTS) models](docs/multimodal/tts.md)
- [GBNF grammars](grammars/README.md)

#### Development

- [How to build](docs/build.md)
- [Running on Docker](docs/docker.md)
- [Build on Android](docs/android.md)
- [Multi-GPU usage](docs/multi-gpu.md)
- [Performance troubleshooting](docs/development/token_generation_performance_tips.md)
- [GGML tips & tricks](https://github.com/ggml-org/llama.cpp/wiki/GGML-Tips-&-Tricks)
- [XCFramework](docs/xcframework.md)
- [Completions](docs/completions.md)
- [Models](docs/models.md)
- [Release process](docs/release.md)

## Contributing

- Contributors can open PRs
- Collaborators will be invited based on contributions
- Maintainers can push to branches in the `llama.cpp` repo and merge PRs into the `master` branch
- Any help with managing issues, PRs and projects is very appreciated!
- Read the [CONTRIBUTING.md](CONTRIBUTING.md) for more information

## Acknowledgements

- [yhirose/cpp-httplib](https://github.com/yhirose/cpp-httplib) - Single-header HTTP server and client, used by `llama-server`, `llama-cli` and model downloading - MIT License
- [google/wuffs](https://github.com/google/wuffs) - Single-file image format decoder, used by multimodal subsystem - Apache 2.0 or MIT License
- [nlohmann/json](https://github.com/nlohmann/json) - Single-header JSON library, used by various tools/examples - MIT License
- [mackron/miniaudio](https://github.com/mackron/miniaudio) - Single-header audio format decoder, used by multimodal subsystem - Public domain or MIT-0
- [sheredom/subprocess.h](https://github.com/sheredom/subprocess.h) - Single-header process launching solution for C and C++, used by `llama-server`, `llama service` and the multimodal subsystem - Public domain
- [Cyan4973/xxHash](https://github.com/Cyan4973/xxHash) - Fast non-cryptographic hash algorithm, used by `llama-gguf-hash` - BSD 2-Clause License
- [clibs/sha1](https://github.com/clibs/sha1) - SHA-1 implementation in C, used by `llama-gguf-hash` - Public domain
- [jb55/sha256.c](https://github.com/jb55/sha256.c) - SHA-256 implementation in C, used by `llama-server`, multimodal subsystem and `llama-gguf-hash` - Public domain
- [jb55/rotate-bits.h](https://github.com/jb55/rotate-bits.h) - Single-header bit rotation helpers, used by `sha256.c` - MIT License
- [google/shaderc](https://github.com/google/shaderc) - Shader compilation library, used by Vulkan backend - Apache 2.0 License
