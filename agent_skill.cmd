@echo off
setlocal DisableDelayedExpansion
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%~dp0tools\agent_skill.ps1" %*
"%~dp0tools\finish.cmd" %errorlevel%
