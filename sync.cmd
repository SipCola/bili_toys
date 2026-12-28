@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "result=1"
set "waitForKey=yes"
if /i "%~1"=="--no-pause" (
    set "waitForKey="
    shift /1
)
powershell.exe -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%~dp0tools\sync.ps1"
set "result=%errorlevel%"
if not defined waitForKey exit /b %result%
"%~dp0tools\finish.cmd" %result%
