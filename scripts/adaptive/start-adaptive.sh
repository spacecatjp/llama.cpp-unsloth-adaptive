#!/usr/bin/env bash
set -eu
if [[ $# != 1 || ! -f "$1" ]]; then
    echo "Usage: ./start-adaptive.sh /path/to/first.gguf" >&2
    exit 1
fi
dir="$(cd "$(dirname "$0")" && pwd)"
export LLAMA_MTP_ADAPTIVE_DEPTH=1 LLAMA_MTP_DRAFT_VOCAB=98304 LLAMA_MTP_DRAFT_HEAD_EXTRA=0
layers=0
if [[ $(uname -s) == Darwin ]]; then layers=-1; fi
exec "$dir/llama-server" -m "$1" --alias adaptive-mtp --host 127.0.0.1 --port 18993 \
  --parallel 1 -c 8192 --ubatch-size 1024 -ngl "$layers" --flash-attn on --jinja --no-webui \
  --spec-type draft-mtp --spec-draft-n-max 3 --spec-draft-sampling probabilistic --spec-draft-n-ubatch 512
