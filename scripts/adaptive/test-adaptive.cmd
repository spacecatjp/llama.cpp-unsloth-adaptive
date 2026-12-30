@echo off
setlocal
cd /d "%~dp0" || exit /b 1
chcp 65001 >nul
echo Asking the local server about binary search. See the server window for adaptive_mtp.
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $headers=@{};if($env:LLAMA_API_KEY){$headers['Authorization']='Bearer '+$env:LLAMA_API_KEY};$body=[IO.File]::ReadAllBytes((Join-Path (Get-Location) 'example.json'));$r=Invoke-WebRequest -UseBasicParsing -Uri 'http://127.0.0.1:18993/v1/chat/completions' -Method Post -ContentType 'application/json; charset=utf-8' -Body $body -Headers $headers -TimeoutSec 180; $stream=$r.RawContentStream;$stream.Position=0;$reader=New-Object IO.StreamReader($stream,[Text.Encoding]::UTF8);$output=$reader.ReadToEnd() | ConvertFrom-Json; [Console]::OutputEncoding=[System.Text.Encoding]::UTF8; [Console]::WriteLine([string]$output.choices[0].message.content)"
if errorlevel 1 (
  echo Request failed. Is the server running on port 18993?
  if /I not "%~1"=="--no-pause" pause
  exit /b 1
)
if /I not "%~1"=="--no-pause" pause
