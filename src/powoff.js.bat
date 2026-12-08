@if (@X)==(@Y) @end /* powoff: shutdown, reboot, sleep, lock, battery. nkcmd package, JScript build, ABI 1..1
@rem nkcmd-features: shutdown reboot logoff lock sleep hibernate cancel battery
@if not defined NKCMD_VER (@echo powoff - part of nkcmd. Install it with: nkcmd pm add powoff>&2&@echo.>&2&@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" powoff --help 1>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -1&@goto :eof)
@set /a ".powoff.bad=((NKCMD_VER-1)|(1-NKCMD_VER))>>31"
@if not "%.powoff.bad%" == "0" (@set ".powoff.bad="&@echo powoff: needs nkcmd ABI 1, this nkcmd has ABI %NKCMD_VER%>&2&@"%WinDir%\System32\cmd.exe" /D /C exit /b -5&@goto :eof)
@set ".powoff.bad="
@if exist "%~dpn0.js" (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~dpn0.js" %*) else (@"%WinDir%\System32\cscript.exe" //nologo //E:JScript "%~f0" %*)
@goto :eof
*/
var A = WScript.Arguments, a = [], sh = new ActiveXObject("WScript.Shell"), WIN = sh.ExpandEnvironmentStrings("%WinDir%"), PC = sh.ExpandEnvironmentStrings("%COMPUTERNAME%");
for (var i = 1; i < A.length; i++) a.push(A(i));
function say(s) { try { WScript.StdOut.WriteLine(s); } catch (e) { s = String(s); for (var j = 0; j < s.length; j++) { try { WScript.StdOut.Write(s.charAt(j)); } catch (x) { WScript.StdOut.Write("?"); } } WScript.StdOut.WriteLine(""); } }
function fail(s) { WScript.StdErr.WriteLine("powoff: " + s); WScript.Quit(-1); }
function help() {
  say("powoff - shutdown, reboot, sleep, lock, battery");
  say("  powoff shutdown|reboot [--in <sec>] [--force]   <computer> OK|FAIL <VERB>; errorlevel = failures");
  say("  powoff logoff|lock|sleep|hibernate               the same line");
  say("  powoff cancel                                    cancels a pending shutdown or reboot");
  say("  powoff battery                                   <percent> AC|BATTERY; errorlevel = percent; -5 without a battery");
  say("  --dry                                            print the command instead of running it");
  say("  sleep hibernates instead when hibernation is on (Windows decides, as with SetSuspendState)");
}
var rest = [], dry = false, force = false, delay = 0;
for (var i = 0; i < a.length; i++) {
  if (a[i] == "--help" || a[i] == "-h" || a[i] == "/?" || a[i] == "-?") { help(); WScript.Quit(0); }
  if (a[i] == "--dry") dry = true;
  else if (a[i] == "--force") force = true;
  else if (a[i] == "--in") { if (!/^\d+$/.test(a[i + 1] || "")) fail("--in needs seconds"); delay = +a[++i]; }
  else if (a[i].substr(0, 2) == "--") fail("unknown option " + a[i]);
  else rest.push(a[i]);
}
if (rest.length != 1) fail("one command (see: nkcmd powoff --help)");
var verb = rest[0].toLowerCase(), SD = '"' + WIN + '\\System32\\shutdown.exe"', RD = '"' + WIN + '\\System32\\rundll32.exe"';
if (verb == "battery") {
  var e = new Enumerator(GetObject("winmgmts:\\\\.\\root\\cimv2").ExecQuery("SELECT EstimatedChargeRemaining, BatteryStatus FROM Win32_Battery"));
  if (e.atEnd()) { WScript.StdErr.WriteLine("powoff: no battery"); WScript.Quit(-5); }
  var b = e.item(), pct = +b.EstimatedChargeRemaining;
  say(pct + " " + (b.BatteryStatus == 1 ? "BATTERY" : "AC"));
  WScript.Quit(pct);
}
var CMD = {
  shutdown: SD + " /s /t " + delay + (force ? " /f" : ""),
  reboot: SD + " /r /t " + delay + (force ? " /f" : ""),
  logoff: SD + " /l" + (force ? " /f" : ""),
  hibernate: SD + " /h",
  cancel: SD + " /a",
  lock: RD + " user32.dll,LockWorkStation",
  sleep: RD + " powrprof.dll,SetSuspendState 0,1,0"
};
if (!CMD[verb]) fail("unknown command " + verb);
if (dry) { say(CMD[verb]); WScript.Quit(0); }
var rc = sh.Run(CMD[verb], 0, true), V = verb.toUpperCase();
if (rc == 0) { say(PC + " OK " + V); WScript.Quit(0); }
say(PC + " FAIL " + V + " " + (rc == 1116 ? "NOTHING_SCHEDULED" : rc == 1190 ? "ALREADY_SCHEDULED" : rc == 5 ? "ACCESS_DENIED" : "ERROR_" + rc));
WScript.Quit(1);
