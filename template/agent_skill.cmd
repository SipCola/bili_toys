@echo off
setlocal DisableDelayedExpansion
call "%~dp0..\agent_skill.cmd" %*
exit /b %errorlevel%
