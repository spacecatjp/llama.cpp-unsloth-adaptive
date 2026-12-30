@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
for %%F in (ggml-cuda.dll cublas64_13.dll cublasLt64_13.dll) do if not exist "%%F" goto setup
set "MODEL=%~f1"
if not defined MODEL goto usage
if not exist "%MODEL%" goto usage
if /I not "%~x1"==".gguf" goto usage
set "LLAMA_MTP_ADAPTIVE_DEPTH=1"
set "LLAMA_MTP_DRAFT_VOCAB=98304"
set "LLAMA_MTP_DRAFT_HEAD_EXTRA=0"
echo Starting Adaptive MTP at http://127.0.0.1:18993/v1 - press Ctrl+C to stop
llama-server.exe -m "%MODEL%" --alias adaptive-mtp --host 127.0.0.1 --port 18993 --parallel 1 -c 8192 --ubatch-size 1024 -ngl -1 --flash-attn on --threads 2 --jinja --no-webui --spec-type draft-mtp --spec-draft-n-max 3 --spec-draft-sampling probabilistic --spec-draft-n-ubatch 512
if errorlevel 1 goto fail
exit /b 0
:setup
echo Run setup-cuda.cmd first.
goto fail
:usage
echo Drag the first Qwen4 GGUF shard onto start-adaptive.cmd.
:fail
pause
exit /b 1
