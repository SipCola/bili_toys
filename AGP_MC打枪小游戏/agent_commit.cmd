@echo off
setlocal DisableDelayedExpansion
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%~dp0agent_commit.ps1" %*
set "result=%errorlevel%"
if /i "%~1"=="--no-pause" exit /b %result%
"%~dp0..\tools\finish.cmd" %result%
