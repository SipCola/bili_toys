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
rem TIMEOUT cannot read redirected stdin. Sleep without reading the input stream.
timeout.exe /t 3 /nobreak >nul 2>&1 || powershell.exe -NoLogo -NoProfile -NonInteractive -Command "Start-Sleep -Seconds 3"
exit /b 0
