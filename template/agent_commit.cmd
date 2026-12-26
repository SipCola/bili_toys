@echo off
setlocal DisableDelayedExpansion
set "waitForKey=yes"
if /i "%~1"=="--no-pause" (
    set "waitForKey="
    shift /1
)
set "agentMode=commit"
if /i "%~1"=="--start" set "agentMode=start"
if /i "%~1"=="--compress" (
    set "agentMode=compress"
    shift /1
)
set "agentText=%~1"
if not "%~2"=="" set "agentText="
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%~dp0agent_commit.ps1"
set "result=%errorlevel%"
if defined waitForKey pause
exit /b %result%
