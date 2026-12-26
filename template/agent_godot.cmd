@echo off
setlocal DisableDelayedExpansion
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%~dp0..\godot\agent_godot.ps1" -Project "%~dp0." -Action "%~1"
exit /b %errorlevel%
