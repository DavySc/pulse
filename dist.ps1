# Makes dist\pulse-VERSION-windows-x64.zip, which is all another computer needs.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
# Without this the program only starts on processors like the one it is built on.
$env:BLOOD_CPU = 'generic'
blood build pulse.main -o pulse.exe
if ($LASTEXITCODE -ne 0) { exit 1 }
$version = (.\pulse.exe --version).Split(' ')[1]
New-Item -ItemType Directory -Force dist | Out-Null
$zip = "dist\pulse-$version-windows-x64.zip"
Compress-Archive -Force -DestinationPath $zip -Path pulse.exe, install.cmd, install.ps1, uninstall.cmd, README.md
Write-Host "$zip  $((Get-FileHash $zip -Algorithm SHA256).Hash)"
