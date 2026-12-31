# Installs the newest release over this one, if there is a newer one. pulse starts this hidden, at most one
# check a day; what came of it is in %LOCALAPPDATA%\pulse\update.txt. A pulse that is running plays on, and
# the new one is there the next time it starts.
param(
    [string]$Dir = $PSScriptRoot,
    [string]$Source = 'https://github.com/DavySc/pulse/releases/latest/download',
    [string]$Settings = "$env:LOCALAPPDATA\pulse",
    [switch]$Now
)
$ErrorActionPreference = 'Stop'
# Drawing the progress makes a download many times slower in Windows PowerShell.
$ProgressPreference = 'SilentlyContinue'
$note = Join-Path $Settings 'update.txt'

function Get-File([string]$Name, [string]$To) {
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 60 -Uri "$Source/$Name" -OutFile $To
}

# After a check that failed, such as without a network, the next start tries again.
if (-not $Now -and (Test-Path $note) -and (Get-Item $note).LastWriteTime -gt (Get-Date).AddDays(-1) -and
    -not ((Get-Content $note -Raw) -like 'Failed*')) { exit 0 }
$lock = New-Object Threading.Mutex($false, 'pulse-update')
try { if (-not $lock.WaitOne(0)) { exit 0 } } catch [Threading.AbandonedMutexException] { }
$temp = Join-Path ([IO.Path]::GetTempPath()) "pulse-$([guid]::NewGuid())"
$code = 0
try {
    New-Item -ItemType Directory -Force $Settings, $temp | Out-Null
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    # One line: the hash and the name of the zip, and the name holds the version.
    $sums = Join-Path $temp 'SHA256SUMS.txt'
    Get-File 'SHA256SUMS.txt' $sums
    if ((Get-Content $sums -Raw) -notmatch '^([0-9A-Fa-f]{64})  (pulse-(\d+\.\d+\.\d+)-windows-x64\.zip)\s*$') { throw 'SHA256SUMS.txt is not as expected.' }
    $hash, $name, $new = $Matches[1], $Matches[2], $Matches[3]
    $old = (& (Join-Path $Dir 'pulse.exe') --version).Split(' ')[1]
    if ([version]$new -le [version]$old) {
        $result = "$old is the newest version."
    } else {
        $zip = Join-Path $temp $name
        Get-File $name $zip
        if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $hash) { throw "$name is damaged." }
        $files = Join-Path $temp 'files'
        Expand-Archive $zip $files
        # The new version brings its own installer, which knows what belongs to it.
        & (Join-Path $files 'install.ps1') -Update -Dir $Dir | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "$new could not be installed." }
        $result = "Updated from $old to $new."
    }
} catch {
    $result = "Failed: $($_.Exception.Message)"
    $code = 1
} finally {
    Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
    $lock.ReleaseMutex()
}
Set-Content $note $result
Write-Host $result
exit $code
