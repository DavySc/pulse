# Makes dist\pulse-VERSION-windows-x64.zip, which is all another computer needs, and the SHA256SUMS.txt that
# update.ps1 looks at.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
# Without this the program only starts on processors like the one it is built on.
$env:BLOOD_CPU = 'generic'
blood build pulse.main -o pulse.exe
if ($LASTEXITCODE -ne 0) { exit 1 }
$version = (.\pulse.exe --version).Split(' ')[1]
New-Item -ItemType Directory -Force dist | Out-Null
$zip = "dist\pulse-$version-windows-x64.zip"
Compress-Archive -Force -DestinationPath $zip -Path pulse.exe, install.cmd, install.ps1, update.ps1, uninstall.cmd, README.md
$line = "$((Get-FileHash $zip -Algorithm SHA256).Hash)  $(Split-Path $zip -Leaf)"
Set-Content dist\SHA256SUMS.txt $line -Encoding ascii
Write-Host $line
