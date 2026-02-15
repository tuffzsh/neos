# One-time setup: download i686-elf toolchain into this project (no system install).
# Run: powershell -ExecutionPolicy Bypass -File tools\setup_c_toolchain.ps1

$url = "https://github.com/lordmilko/i686-elf-tools/releases/download/7.1.0/i686-elf-tools-windows.zip"
$projectRoot = Join-Path $PSScriptRoot ".."
$targetDir = Join-Path $PSScriptRoot "i686-elf"
$zipPath = Join-Path $env:TEMP "i686-elf-tools-windows.zip"
$extractPath = Join-Path $env:TEMP "i686-elf-tools-extract"

if (Test-Path (Join-Path $targetDir "bin\i686-elf-gcc.exe")) {
    Write-Host "Toolchain already present at $targetDir"
    exit 0
}

Write-Host "Downloading i686-elf toolchain (~290 MB)..."
Write-Host "URL: $url"
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $url -OutFile $zipPath -UseBasicParsing
} catch {
    Write-Host "Download failed. Open this page and download the Windows zip manually:"
    Write-Host "https://github.com/lordmilko/i686-elf-tools/releases/tag/7.1.0"
    Write-Host "Extract it so that: NeOS\tools\i686-elf\bin\i686-elf-gcc.exe exists."
    exit 1
}

Write-Host "Extracting..."
if (Test-Path $extractPath) { Remove-Item $extractPath -Recurse -Force }
Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force
Remove-Item $zipPath -Force -ErrorAction SilentlyContinue

$top = Get-ChildItem $extractPath -Directory
if ($top.Count -eq 1) {
    $src = $top[0].FullName
} else {
    $src = $extractPath
}
if (!(Test-Path (Join-Path $src "bin\i686-elf-gcc.exe"))) {
    Write-Host "Unexpected zip layout. Look for bin\i686-elf-gcc.exe inside the extracted folder."
    Write-Host "Extract the zip so that: NeOS\tools\i686-elf\bin\i686-elf-gcc.exe exists."
    exit 1
}

if (Test-Path $targetDir) { Remove-Item $targetDir -Recurse -Force }
New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
Copy-Item -Path (Join-Path $src "*") -Destination $targetDir -Recurse -Force
Remove-Item $extractPath -Recurse -Force

Write-Host "Done. Toolchain is at: $targetDir"
Write-Host "Run compile_c.bat to build the C kernel."
