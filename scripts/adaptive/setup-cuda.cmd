@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || exit /b 1
echo Adaptive MTP - GPU setup for Windows x64
echo Downloads up to 823 MB from GitHub (Unsloth) and NVIDIA.
echo See README.txt and https://docs.nvidia.com/cuda/archive/13.0.0/eula/index.html
echo Only ggml-cuda.dll and two cuBLAS DLLs will be installed in this folder.
if /I not "%~1"=="--yes" (
    choice /M "Continue"
    if errorlevel 2 exit /b 1
)
powershell.exe -NoLogo -NoProfile -NonInteractive -Command ^
 "$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem;" ^
 "function CheckFile($path,$sha){if(!(Test-Path -LiteralPath $path -PathType Leaf)){return $false};$h=[Security.Cryptography.SHA256]::Create();$stream=[IO.File]::OpenRead($path);try{return ([BitConverter]::ToString($h.ComputeHash($stream)).Replace('-','') -eq $sha)}finally{$stream.Dispose();$h.Dispose()}};" ^
 "function FetchLibs($url,$digest,$items) {" ^
 "$leaf=[IO.Path]::GetFileName($url);$zip=Join-Path (Get-Location) $leaf; $own=$false; $missing=@();" ^
 "foreach($item in $items.Keys){$dst=Join-Path (Get-Location) ([IO.Path]::GetFileName($item)); if(!(CheckFile $dst $items[$item])){if(Test-Path -LiteralPath $dst){throw ('Unexpected existing DLL. Extract to a new directory: '+$dst)}; $missing+=$item}};" ^
 "if(!$missing.Count){return}; if(!(Test-Path -LiteralPath $zip)){$zip=Join-Path ([IO.Path]::GetTempPath()) ([IO.Path]::GetRandomFileName());$own=$true};" ^
 "try{if($own){Write-Host ('Downloading '+$leaf); & curl.exe --fail --location --proto '=https' --proto-redir '=https' --retry 2 --output $zip $url; if($LASTEXITCODE){throw 'Download failed'}};" ^
 "if(!(CheckFile $zip $digest)){throw ('Archive SHA256 failed: '+$leaf)}; $z=[IO.Compression.ZipFile]::OpenRead($zip);" ^
 "try{foreach($item in $missing){$entry=$z.GetEntry($item);if(!$entry){throw ('Missing entry '+$item)}; $dst=Join-Path (Get-Location) $entry.Name; $tmp=$dst+'.'+[IO.Path]::GetRandomFileName();" ^
 "try{[IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$tmp);if(!(CheckFile $tmp $items[$item])){throw 'DLL SHA256 failed'};[IO.File]::Move($tmp,$dst);Write-Host ('Verified '+$entry.Name)}finally{if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}}}}finally{$z.Dispose()}" ^
 "}finally{if($own -and (Test-Path -LiteralPath $zip)){Remove-Item -LiteralPath $zip}}};" ^
 "FetchLibs 'https://github.com/unslothai/llama.cpp/releases/download/b13729-mix-2232914/app-b13729-mix-2232914-windows-x64-cuda13-newer.zip' '9ad35f44c04204aa10840b5bacd1a9107e5e69c1bede3dc2701fe2b130b07b4c' @{'ggml-cuda.dll'='19b81be444d5df8c0f2cf8db3fb634234ce6a56b18343b365a41e00633b79a98'};" ^
 "FetchLibs 'https://developer.download.nvidia.com/compute/cuda/redist/libcublas/windows-x86_64/libcublas-windows-x86_64-13.0.0.19-archive.zip' 'c8fb12715b9639f51983315cc4b195e272128c675aa3766b13c4f470b892e6c8' @{'libcublas-windows-x86_64-13.0.0.19-archive/bin/x64/cublas64_13.dll'='5d083083cdd613577496791dd96d00fe3a78c955684b53ca46a8ffa3e0b1e170';'libcublas-windows-x86_64-13.0.0.19-archive/bin/x64/cublasLt64_13.dll'='e1c26671801ecd435baf97c6e9cfe28196cf55005c2039356b48030b09ce5dd5'}"
if errorlevel 1 goto failed
llama-server.exe --list-devices
if errorlevel 1 goto failed
echo Setup finished. Confirm CUDA0 is listed above before starting.
if /I not "%~1"=="--yes" pause
exit /b 0
:failed
echo Setup failed. See README.txt for requirements.
if /I not "%~1"=="--yes" pause
exit /b 1
