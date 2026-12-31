# Tries installing, updating and removing with what `dist.ps1` made, in a folder of its own: nothing of the
# user's is touched. Needs Python, for a web server.
$ErrorActionPreference = 'Stop'
$root = Join-Path ([IO.Path]::GetTempPath()) "pulse tests $([guid]::NewGuid())"
# Where pulse looks for its own update.ps1.
$env:LOCALAPPDATA = Join-Path $root 'local'
$dir = Join-Path $env:LOCALAPPDATA 'Programs\pulse'
$settings = Join-Path $env:LOCALAPPDATA 'pulse'
$note = Join-Path $settings 'update.txt'
$menu = Join-Path $root 'menu'
$web = Join-Path $root 'web'
$key = "Software\pulse-tests-$([guid]::NewGuid())"
$shell = (Get-Process -Id $PID).Path
$exe = Join-Path $dir 'pulse.exe'

function Assert([bool]$Ok, [string]$What) {
    if (-not $Ok) { throw "Not so: $What" }
    Write-Host "ok: $What"
}
function Run([string]$Script) {
    & $shell -NoProfile -ExecutionPolicy Bypass -File $Script @args | Out-Host
    $LASTEXITCODE
}
function Update { Run (Join-Path $dir 'update.ps1') -Source $url @args }
# A pulse of long ago, which stays running when asked to wait.
function Set-OldPulse { Get-ChildItem $dir -Filter 'pulse.exe*' | Remove-Item; Copy-Item (Join-Path $root 'old.exe') $exe }

New-Item -ItemType Directory $dir, $settings, $menu, $web | Out-Null
$server = $waiting = $null
try {
    Copy-Item dist\*.zip, dist\SHA256SUMS.txt $web
    $zip = Get-ChildItem $web -Filter *.zip
    $version = $zip.Name.Split('-')[1]
    $package = Join-Path $root 'package'
    Expand-Archive $zip.FullName $package
    $code = 'public class P { public static void Main(string[] a) { if (a[0] == "wait") System.Threading.Thread.Sleep(120000); else System.Console.WriteLine("pulse 0.0.1"); } }'
    # Only Windows PowerShell can make a program this way.
    & "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "Add-Type -OutputType ConsoleApplication -OutputAssembly '$root\old.exe' -TypeDefinition '$($code.Replace('"', '\"'))'"
    $port = Get-Random -Minimum 20000 -Maximum 40000
    $url = "http://127.0.0.1:$port"
    $server = Start-Process python -ArgumentList '-m', 'http.server', $port, '--bind', '127.0.0.1' -WorkingDirectory $web -PassThru -WindowStyle Hidden
    for ($i = 0; $i -lt 50; $i++) { try { Invoke-WebRequest -UseBasicParsing $url | Out-Null; break } catch { Start-Sleep -Milliseconds 200 } }

    Assert ((Run (Join-Path $package 'install.ps1') -Dir $dir -Menu $menu -EnvKey $key) -eq 0) 'it installs'
    Assert ((& $exe --version) -eq "pulse $version") 'the installed program starts'
    Assert (Test-Path (Join-Path $menu 'pulse.lnk')) 'it is in the menu'

    Assert ((Update) -eq 0 -and (Get-Content $note) -eq "$version is the newest version.") 'the newest version stays'

    Set-OldPulse
    Remove-Item (Join-Path $menu 'pulse.lnk')
    Assert ((Update) -eq 0 -and (& $exe --version) -eq 'pulse 0.0.1') 'a second look on one day does nothing'

    $waiting = Start-Process $exe -ArgumentList 'wait' -PassThru -WindowStyle Hidden
    Assert ((Update -Now) -eq 0 -and (& $exe --version) -eq "pulse $version") 'it updates while the old one runs'
    Assert ((Get-Content $note) -eq "Updated from 0.0.1 to $version.") 'it says so'
    Assert (-not $waiting.HasExited) 'the old one keeps running'
    Assert (-not (Test-Path (Join-Path $menu 'pulse.lnk'))) 'a menu entry the user removed stays away'
    Stop-Process $waiting; $waiting.WaitForExit()

    Set-OldPulse
    $sums = Join-Path $web 'SHA256SUMS.txt'
    $good = Get-Content $sums
    Set-Content $sums ('0' * 64 + $good.Substring(64))
    Assert ((Update -Now) -eq 1 -and (Get-Content $note) -like 'Failed*damaged*') 'a damaged download is refused'
    Assert ((& $exe --version) -eq 'pulse 0.0.1') 'and the old version stays'
    Set-Content $sums $good
    Assert ((Update) -eq 0 -and (& $exe --version) -eq "pulse $version") 'after a failure the next start tries again'

    # pulse itself: it starts the script before it finds that it has no terminal here.
    $script = Join-Path $dir 'update.ps1'
    $mark = Join-Path $root 'started'
    $music = Join-Path $root 'a.flac'
    $b = New-Object byte[] 106
    [byte[]](0x66, 0x4c, 0x61, 0x43, 0x80, 0, 0, 34, 16, 0, 16, 0, 0, 0, 0, 0, 0, 0, 0x0a, 0xc4, 0x42, 0xf0, 0, 6, 0xba, 0xa8) | ForEach-Object { $i = 0 } { $b[$i++] = $_ }
    [IO.File]::WriteAllBytes($music, $b)
    # The real script, but told to look here, where the same files now pass for a much newer version.
    $next = 'pulse-99.0.0-windows-x64.zip'
    Rename-Item $zip.FullName $next
    Set-Content $sums "$($good.Substring(0, 64))  $next"
    Copy-Item $script (Join-Path $root 'real.ps1')
    $log = Join-Path $root 'log.txt'
    Set-Content $script "Set-Content '$log' started; Start-Sleep 3; try { & '$root\real.ps1' -Dir '$dir' -Source '$url' -Now *>> '$log' } catch { `$_ | Out-String | Add-Content '$log' }; Set-Content '$mark' yes"
    $env:PULSE_NO_UPDATE = '1'
    cmd /c "`"$exe`" `"$music`" >nul 2>nul"
    Start-Sleep 6
    Assert (-not (Test-Path $mark)) 'PULSE_NO_UPDATE stops it'
    $env:PULSE_NO_UPDATE = $null
    cmd /c "`"$exe`" `"$music`" >nul 2>nul"
    Assert (-not (Test-Path $mark)) 'pulse does not wait for the update'
    for ($i = 0; $i -lt 200 -and -not (Test-Path $mark); $i++) { Start-Sleep -Milliseconds 200 }
    Write-Host "marker: $(Test-Path $mark); note: $(Get-Content $note); log: $(Get-Content $log -ErrorAction SilentlyContinue)"
    # DIAG
    foreach ($m in 'detached') {
        Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public class D { [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)] public struct SI { public int cb; public string a,b,c; public int d,e,f,g,h,i,j,k; public short l,m; public IntPtr n,o,p,q; } [StructLayout(LayoutKind.Sequential)] public struct PI { public IntPtr a,b; public int c,d; } [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] public static extern bool CreateProcess(string a, string b, IntPtr c, IntPtr d, bool e, uint f, IntPtr g, string h, ref SI i, out PI j); }'
        foreach ($flag in 8, 0x8000000) {
            Remove-Item $log -ErrorAction SilentlyContinue
            $si = New-Object D+SI; $si.cb = [Runtime.InteropServices.Marshal]::SizeOf($si); $pi = New-Object D+PI
            $made = [D]::CreateProcess("$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe", "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command `"Set-Content '$log' begin; `$x = & '$exe' --version; Add-Content '$log' ('got ' + `$x)`"", 0, 0, $false, $flag, 0, $env:SystemRoot, [ref]$si, [ref]$pi)
            Start-Sleep 8
            Write-Host "flag $flag made ${made}: $(Get-Content $log -ErrorAction SilentlyContinue)"
        }
    }
    Assert ((Test-Path $mark) -and (Get-Content $note) -eq "Updated from $version to 99.0.0.") 'pulse updates itself after it has ended'

    Set-Content (Join-Path $settings 'volume.txt') '70'
    Assert ((Run (Join-Path $dir 'install.ps1') -Remove -Dir $dir -Menu $menu -EnvKey $key) -eq 0) 'it can be removed'
    Assert (-not (Test-Path $dir) -and -not (Test-Path $settings)) 'nothing is left'
} finally {
    foreach ($p in $server, $waiting) { if ($p -and -not $p.HasExited) { Stop-Process $p -ErrorAction SilentlyContinue } }
    Remove-Item "HKCU:\$key" -Recurse -ErrorAction SilentlyContinue
    Remove-Item $root -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host 'All of it works.'
exit 0
