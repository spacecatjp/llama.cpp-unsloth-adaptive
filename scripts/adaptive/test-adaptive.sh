#!/usr/bin/env bash
set -eu
dir="$(cd "$(dirname "$0")" && pwd)"
curl --fail-with-body -sS -H 'Content-Type: application/json' --data-binary "@$dir/example.json" http://127.0.0.1:18993/v1/chat/completions
echo
