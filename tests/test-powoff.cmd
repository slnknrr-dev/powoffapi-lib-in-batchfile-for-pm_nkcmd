@rem powoff tests through nkcmd. Usage: tests\test-powoff.cmd   (errorlevel = number of failed checks)
@rem Works on a temporary copy of nkcmd.cmd with its own LOCALAPPDATA.
@setlocal
@set "NK=%NKCMD%"
@if not defined NK set "NK=%~dp0..\..\..\nkcmd-cli-in-batchfile-for-sysadmin\main\nkcmd.cmd"
@set "T=%TEMP%\powoff-test-%RANDOM%%RANDOM%"
@mkdir "%T%\lad"
@set "LOCALAPPDATA=%T%\lad"
@copy /y "%NK%" "%T%\nkcmd.cmd" >NUL
@set "N=%T%\nkcmd.cmd"
@set /a "FAILS=0, CHECKS=0"
@call "%~dp0..\build.cmd" >NUL
@call :rc 0 "build"
@call "%N%" pm add "%~dp0..\dist\powoff.nkpkg" >NUL
@call :rc 0 "pm add"
@rem every check runs once per build: NKCMD_HOST puts that build first, and a command it lacks (-9) still reaches the other
@for %%H in (js ps) do @call :suite %%H
@set "NKCMD_HOST="
@echo # %CHECKS% checks, %FAILS% failed
@rmdir /s /q "%T%" 2>NUL
@endlocal&@exit /b %FAILS%

:suite
@set "NKCMD_HOST=%~1"
@echo # build: %~1
@call "%N%" pm ls >"%T%\o.txt"
@call :has "+%~1 " "the %~1 build is installed"
@call "%N%" powoff --help >"%T%\o.txt"
@call :rc 0 "--help"
@call :first "powoff - shutdown, reboot, sleep, lock, battery" "--help: first line"
@call "%N%" powoff --no-such-option >NUL 2>NUL
@call :rc -1 "unknown option: -1"

@call "%N%" powoff shutdown --in 30 --force --dry >"%T%\o.txt"
@call :rc 0 "--dry: 0"
@call :has "/s /t 30 /f" "shutdown --in 30 --force"
@call "%N%" powoff reboot --dry >"%T%\o.txt"
@call :has "/r /t 0" "reboot"
@call "%N%" powoff lock --dry >"%T%\o.txt"
@call :has "user32.dll,LockWorkStation" "lock"
@call "%N%" powoff sleep --dry >"%T%\o.txt"
@call :has "powrprof.dll,SetSuspendState 0,1,0" "sleep"
@call "%N%" powoff cancel >"%T%\o.txt"
@call :has " CANCEL" "cancel runs and reports"
@call "%N%" powoff battery >"%T%\o.txt" 2>NUL
@set "RC=%ERRORLEVEL%"
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%RC%" == "-5" (@if not defined GOT (@call :ok "battery: no battery, -5") else (@call :fail "battery: -5 with output"))
@if not "%RC%" == "-5" (@echo %GOT%| "%WinDir%\System32\findstr.exe" /r /c:"^%RC% [AB][CA]" >NUL && (@call :ok "battery: errorlevel = percent") || (@call :fail "battery: errorlevel %RC%, line %GOT%"))
@call "%N%" powoff dance >NUL 2>NUL
@call :rc -1 "unknown command: -1"
@call "%N%" powoff reboot --in soon >NUL 2>NUL
@call :rc -1 "--in needs seconds: -1"

@goto :eof

:rc
@set "GOT=%ERRORLEVEL%"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (errorlevel %GOT%)")
@goto :eof

:first
@set "GOT="
@set /p GOT=<"%T%\o.txt"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (got: %GOT%)")
@goto :eof

:lines
@for /f %%C in ('@type "%T%\o.txt" ^| "%WinDir%\System32\find.exe" /c /v ""') do @set "GOT=%%C"
@if "%GOT%" == "%~1" (@call :ok "%~2") else (@call :fail "%~2 (lines: %GOT%)")
@goto :eof

:has
@"%WinDir%\System32\findstr.exe" /l /c:"%~1" "%T%\o.txt" >NUL && (@call :ok "%~2") || (@call :fail "%~2")
@goto :eof

:ok
@set /a "CHECKS+=1"
@echo ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof

:fail
@set /a "CHECKS+=1, FAILS+=1"
@echo not ok %CHECKS% - [%NKCMD_HOST%] %~1
@goto :eof
