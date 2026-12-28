@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Called as the final line of a launcher. Keep its exit code and stdout intact.
set "result=%~1"
if not defined result set "result=0"
if "%BILI_NO_PAUSE%"=="1" exit /b %result%
if not "%result%"=="0" (
    pause 1>&2
    exit /b %result%
)
rem Show a 3, 2, 1 countdown in the same console without clearing earlier output.
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "foreach ($n in 3,2,1) { [Console]::Out.WriteLine($n); [Console]::Out.Flush(); Start-Sleep -Seconds 1 }"
exit /b 0
