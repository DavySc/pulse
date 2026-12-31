# Installs pulse for this user, or removes it again. Needs no administrator.
# -Update only replaces the files, and leaves the menu and PATH as the user has them.
# The last four parameters are there to try it out without touching the real places.
param(
    [switch]$Remove,
    [switch]$Update,
    [string]$Dir = "$env:LOCALAPPDATA\Programs\pulse",
    [string]$Menu = [Environment]::GetFolderPath('Programs'),
    [string]$EnvKey = 'Environment',
    [string]$Settings = "$env:LOCALAPPDATA\pulse"
)
$ErrorActionPreference = 'Stop'
$files = 'pulse.exe', 'install.ps1', 'update.ps1', 'uninstall.cmd'
$link = Join-Path $Menu 'pulse.lnk'

# Puts the files in place, all or none. A program that runs cannot be overwritten but can be renamed, so what
# was there steps aside, and is removed the next time.
function Install-Files {
    $aside = ".$([guid]::NewGuid()).old"
    $done = @()
    try {
        foreach ($f in $files) { Copy-Item (Join-Path $PSScriptRoot $f) (Join-Path $Dir "$f.new") -Force }
        foreach ($f in $files) {
            $to = Join-Path $Dir $f
            $done += $to
            if (Test-Path $to) { Move-Item $to "$to$aside" }
            Move-Item "$to.new" $to
        }
    } catch {
        foreach ($to in $done) { if (Test-Path "$to$aside") { Move-Item "$to$aside" $to -Force } }
        foreach ($f in $files) { Remove-Item (Join-Path $Dir "$f.new") -ErrorAction SilentlyContinue }
        throw
    }
    Remove-Old
}

function Remove-Old { Get-ChildItem $Dir -Filter '*.old' -ErrorAction SilentlyContinue | Remove-Item -ErrorAction SilentlyContinue }

# Adds the folder to the user's PATH or takes it out, and leaves %NAMES% in the rest as they are.
function Set-UserPath([bool]$Add) {
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($EnvKey)
    $old = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    $parts = @($old -split ';' | Where-Object { $_ -and $_.TrimEnd('\') -ne $Dir })
    if ($Add) { $parts += $Dir }
    $new = $parts -join ';'
    if ($new -ne $old) { $key.SetValue('Path', $new, 'ExpandString') }
    $key.Close()
    # Setting any variable this way tells running programs that the environment changed.
    [Environment]::SetEnvironmentVariable('PULSE_INSTALL', $null, 'User')
}

try {
    if ($Remove) {
        Set-UserPath $false
        if (Test-Path $link) { Remove-Item $link }
        foreach ($f in $files) { $p = Join-Path $Dir $f; if (Test-Path $p) { Remove-Item $p } }
        Remove-Old
        if ((Test-Path $Dir) -and -not (Get-ChildItem $Dir -Force)) { Remove-Item $Dir }
        foreach ($f in 'volume.txt', 'session.txt', 'server.txt', 'update.txt') { $p = Join-Path $Settings $f; if (Test-Path $p) { Remove-Item $p } }
        if ((Test-Path $Settings) -and -not (Get-ChildItem $Settings -Force)) { Remove-Item $Settings }
        Write-Host 'pulse is removed. Your music was not touched.'
        exit 0
    }
    if (-not [Environment]::Is64BitOperatingSystem) { throw 'pulse needs 64-bit Windows.' }
    if (-not (Test-Path (Join-Path $PSScriptRoot 'pulse.exe'))) {
        throw 'pulse.exe is not next to this file. Extract the whole zip first, then run install.cmd from there.'
    }
    foreach ($f in $files) { Unblock-File (Join-Path $PSScriptRoot $f) }
    # Tried before it replaces one that works.
    & (Join-Path $PSScriptRoot 'pulse.exe') --version
    if ($LASTEXITCODE -ne 0) { throw "pulse does not start on this computer (code $LASTEXITCODE)." }
    New-Item -ItemType Directory -Force $Dir | Out-Null
    Install-Files
    if ($Update) { exit 0 }
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
    $s.TargetPath = "$env:SystemRoot\System32\cmd.exe"
    # The window stays open if there is something to read, such as that there is no music.
    $s.Arguments = "/c `"`"$Dir\pulse.exe`" || pause`""
    $s.WorkingDirectory = $env:USERPROFILE
    $s.IconLocation = "$env:SystemRoot\System32\imageres.dll,103"
    $s.Description = 'FLAC player'
    $s.Save()
    Set-UserPath $true
    Write-Host "Installed in $Dir"
    Write-Host 'Start it from the Start menu, or open a new terminal and type: pulse'
} catch {
    Write-Host "That did not work: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
