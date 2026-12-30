# Adaptive MTP benchmark

The source is based on the [Unsloth b13729-mix-2232914 release archive](https://github.com/unslothai/llama.cpp/releases/download/b13729-mix-2232914/llama.cpp-source-b13729-mix-2232914.tar.gz). The release contains a combined source snapshot. The Git tag alone has different contents.

![Median throughput by task](results-en.svg)

[日本語グラフ](results-ja.svg) · [Individual measurements](runs.csv) · [Usage and results](../../README.md)

## Test procedure

1. Use the same server binary for all runs. The measured Windows build used MSVC 19.44, SDK 10.0.26100.0, Release mode, AVX2, dynamic backend loading and the matching Unsloth CUDA backend DLL. The CUDA kernels were reused. The machine had an RTX 5090 32 GB and a Ryzen 7 9800X3D.
2. Use [the tested model revision](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/tree/1fd6d135325831c0cfa7178c95a564cf1eee89bc/UD-Q4_K_XL) with both shards and `mmproj-F16.gguf` in the model root. The requests are text-only. All 42 layers were on the GPU.
3. Start a fresh server for each pair of `AUTO` and `DEPTH` values in order (1, 3), (0, 3), (0, 1). Use the command below. The fixed context size and disabled memory fitting are specific to the test machine.
4. Warm up once with the Python prompt. Send the nine prompts below in order, one request at a time, for three rounds. Start a fresh conversation for each request. Keep the server running between prompts in the same configuration.
5. Take the median of the server's `timings.predicted_per_second` for each task. Compare the unrounded medians. Prompt processing and the warm-up are excluded. Outputs were cut at 1,024 tokens. No code was executed or graded.

## Server settings

~~~bash
SERVER="./build/bin/llama-server"
MODELS="/path/to/Qwen4-35B-A3B-GGUF"
AUTO=1
DEPTH=3
export GGML_CUDA_KEEPALIVE=1
export GGML_CUDA_HC_PROMPT_FUSE=1
export GGML_CUDA_MMQ_FIXUP_FAST=1
export LLAMA_QSA_COMPACT_INDEXER=1
export GGML_CUDA_MOE_REDUCE_INPLACE=1
export LLAMA_SHARE_COMPUTE_BUFFERS=1
export LLAMA_MTP_DRAFT_HEAD_VIEW=1
export LLAMA_SHARE_ENCODER_BUFFERS=1
export LLAMA_SERVER_LM_TAIL_MERGE=1
export LLAMA_SHARED_LOGITS_PRESERVE=1
export LLAMA_MTP_DRAFT_VOCAB=98304
export LLAMA_MTP_DRAFT_HEAD_EXTRA=0
LLAMA_MTP_ADAPTIVE_DEPTH="$AUTO" "$SERVER" -m "$MODELS/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf" \
  --alias Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002 \
  --host 127.0.0.1 \
  --port 18993 \
  --parallel 1 \
  --flash-attn on \
  --no-context-shift \
  -c 150272 \
  --ubatch-size 1024 \
  -ngl -1 \
  --fit off \
  --threads 2 \
  --jinja \
  --verbosity 4 \
  --spec-type draft-mtp \
  --spec-draft-n-max "$DEPTH" \
  --spec-draft-sampling probabilistic \
  --spec-draft-n-ubatch 512 \
  --cache-ram 8192 \
  --load-mode none \
  --lazy-mode off \
  --no-webui \
  --mmproj "$MODELS/mmproj-F16.gguf" \
  --chat-template-kwargs '{"preserve_thinking": true}'
~~~

## Request body

POST to `/v1/chat/completions`, replacing the message with each prompt.

~~~json
{
  "model": "Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002",
  "stream": true,
  "stream_options": {
    "include_usage": true
  },
  "max_tokens": 1024,
  "temperature": 0,
  "top_k": 20,
  "top_p": 0.8,
  "min_p": 0,
  "presence_penalty": 1.5,
  "frequency_penalty": 0,
  "repeat_penalty": 1,
  "chat_template_kwargs": {
    "enable_thinking": false,
    "reasoning_effort": "off"
  },
  "messages": [
    {
      "role": "user",
      "content": "PROMPT"
    }
  ]
}
~~~

## Prompts

### Japanese / 日本語

> 家庭用の太陽光発電と蓄電池の仕組みを中学生に向けて日本語で3000字程度で説明してください。晴れの日と雨の日の比較、一日の電力収支の計算例、よくある誤解を含めてください。

### English / 英語

> Explain how home solar panels and battery storage work to middle school students in English in about 1,500 words. Compare sunny and rainy days, give an example calculation of a daily energy balance, and address common misconceptions.

### Chinese / 中国語

> 请用中文向初中生介绍家用太阳能发电和蓄电池的工作原理，篇幅约为3000字。请比较晴天和雨天的情况，给出一天电量收支的计算示例，并解释常见的误解。

### Korean / 韓国語

> 가정용 태양광 발전과 축전지의 원리를 중학생이 이해할 수 있도록 한국어로 3000자 정도 설명해 주세요. 맑은 날과 비 오는 날을 비교하고, 하루 전력 수지 계산 예시와 흔한 오해를 포함해 주세요.

### Python

> Write a complete Python 3.11 CSV sales report CLI with streaming input, Decimal amounts, validation, monthly summaries, refunds, JSON output and at least 12 unittest cases. Output only the complete source code.

### JavaScript

> Write a complete JavaScript (Node.js) CSV sales report CLI with streaming input, integer cents, validation, monthly summaries, refunds, JSON output and at least 12 node:test cases. Output only the complete source code.

### C++

> Write a complete C++20 CSV sales report CLI with streaming input, integer cents, validation, monthly summaries, refunds, JSON output and at least 12 unit test cases. Output only the complete source code.

### Rust

> Write a complete Rust CSV sales report CLI with streaming input, integer cents, validation, monthly summaries, refunds, JSON output and at least 12 unit test cases. Output only the complete source code.

### SQL

> Write 30 distinct analytical queries in SQLite for orders(id,user_id,created_at,amount), refunds(order_id,amount,created_at), users(id,joined_at). Include cohort retention, net revenue, rolling averages and rankings. Give a comment explaining each query. Return SQL only.
