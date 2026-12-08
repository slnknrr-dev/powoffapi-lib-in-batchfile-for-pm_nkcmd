@rem powoff: shutdown, reboot, sleep, lock, battery. nkcmd package, PowerShell build, ABI 1..1
@rem nkcmd-features: shutdown reboot logoff lock sleep hibernate cancel battery
@if not defined NKCMD_VER (@echo powoff - part of nkcmd. Install it with: nkcmd pm add powoff, then: nkcmd powoff --help>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".powoff.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.powoff.bad%" == "0" (@set ".powoff.bad="&@echo powoff: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".powoff.bad="&@set "NK_SELF=%~f0"&@set NK_ARGS=%*
@"%WinDir%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NK_SELF);iex $t.Substring($t.IndexOf('#PS'+'-BEGIN'))"
@rem the main script is a .cmd, so "set" clears the errorlevel even in this .bat: give it back in the same line
@set "NK_SELF="&@set "NK_ARGS="&@"%WinDir%\System32\cmd.exe" /D /C exit /b %ERRORLEVEL%
@goto :eof
#PS-BEGIN
$ErrorActionPreference = 'Stop'
$PKG = 'powoff'
# PowerShell 2.0 compatible. Exit codes with "exit N" (also from functions); [Environment]::Exit costs seconds.
function Say([string]$s) { [Console]::Out.WriteLine($s) }
function Warn([string]$s) { [Console]::Error.WriteLine("${PKG}: $s") }
function Fail([string]$s) { Warn $s; exit -1 }
function IsHelp([string]$x) { $x -eq '--help' -or $x -eq '-h' -or $x -eq '/?' -or $x -eq '-?' }
$argv = @(); foreach ($m in [regex]::Matches([string]$env:NK_ARGS, '"([^"]*)"|(\S+)')) { if ($m.Groups[1].Success) { $argv += $m.Groups[1].Value } else { $argv += $m.Groups[2].Value } }
$CMD = ''; if ($argv.Count) { $CMD = $argv[0] }
$a = @($argv | Select-Object -Skip 1)
# native code is compiled once into %LOCALAPPDATA%\nkcmd.cli\native, named by a hash of its source
function Use-Native([string]$code, [string]$type) {
  if ($type -as [type]) { return }
  $dir = Join-Path $env:LOCALAPPDATA 'nkcmd.cli\native'
  $sha = [BitConverter]::ToString([Security.Cryptography.SHA1]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($code))).Replace('-', '').Substring(0, 16)
  $dll = Join-Path $dir "$PKG-$sha.dll"
  if (-not (Test-Path $dll)) {
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory $dir | Out-Null }
    $tmp = "$dll.$PID.tmp"
    Add-Type -TypeDefinition $code -OutputAssembly $tmp -OutputType Library
    try { Move-Item $tmp $dll -Force } catch { $dll = $tmp }
  }
  if (-not ($type -as [type])) { Add-Type -Path $dll }
}
function Help {
  Say 'powoff - shutdown, reboot, sleep, lock, battery'
  Say '  powoff shutdown|reboot [--in <sec>] [--force]   <computer> OK|FAIL <VERB>; errorlevel = failures'
  Say '  powoff logoff|lock|sleep|hibernate               the same line'
  Say '  powoff cancel                                    cancels a pending shutdown or reboot'
  Say '  powoff battery                                   <percent> AC|BATTERY; errorlevel = percent; -5 without a battery'
  Say '  --dry                                            print the command instead of running it'
  Say '  sleep hibernates instead when hibernation is on (Windows decides, as with SetSuspendState)'
}
$dry = $false; $force = $false; $delay = 0; $rest = @()
for ($i = 0; $i -lt $a.Count; $i++) {
  $x = $a[$i]
  if (IsHelp $x) { Help; exit 0 }
  if ($x -eq '--dry') { $dry = $true; continue }
  if ($x -eq '--force') { $force = $true; continue }
  if ($x -eq '--in') { if ($i + 1 -ge $a.Count -or $a[$i + 1] -notmatch '^\d+$') { Fail '--in needs seconds' }; $i++; $delay = [int]$a[$i]; continue }
  if ($x.StartsWith('--')) { Fail "unknown option $x" }
  $rest += $x
}
if ($rest.Count -ne 1) { Fail 'one command (see: nkcmd powoff --help)' }
$verb = $rest[0].ToLower()
if ($verb -eq 'battery') {
  $b = @(Get-WmiObject Win32_Battery)
  if (-not $b.Count) { Warn 'no battery'; exit -5 }
  $pct = [int]$b[0].EstimatedChargeRemaining; $src = 'AC'; if ($b[0].BatteryStatus -eq 1) { $src = 'BATTERY' }
  Say "$pct $src"; exit $pct
}
$SD = '"' + $env:WinDir + '\System32\shutdown.exe"'; $RD = '"' + $env:WinDir + '\System32\rundll32.exe"'
$f = ''; if ($force) { $f = ' /f' }
$CMDS = @{
  'shutdown' = "$SD /s /t $delay$f"; 'reboot' = "$SD /r /t $delay$f"; 'logoff' = "$SD /l$f"; 'hibernate' = "$SD /h"; 'cancel' = "$SD /a"
  'lock' = "$RD user32.dll,LockWorkStation"; 'sleep' = "$RD powrprof.dll,SetSuspendState 0,1,0"
}
if (-not $CMDS.ContainsKey($verb)) { Fail "unknown command $verb" }
if ($dry) { Say $CMDS[$verb]; exit 0 }
& (Join-Path $env:WinDir 'System32\cmd.exe') /d /c ('"' + $CMDS[$verb] + '" >NUL 2>NUL'); $rc = $LASTEXITCODE
$pc = $env:COMPUTERNAME; $V = $verb.ToUpper()
if ($rc -eq 0) { Say "$pc OK $V"; exit 0 }
$why = "ERROR_$rc"; if ($rc -eq 1116) { $why = 'NOTHING_SCHEDULED' } elseif ($rc -eq 1190) { $why = 'ALREADY_SCHEDULED' } elseif ($rc -eq 5) { $why = 'ACCESS_DENIED' }
Say "$pc FAIL $V $why"; exit 1
