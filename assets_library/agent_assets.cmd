@echo off
setlocal DisableDelayedExpansion
if not defined BILI_ASSETS_PROJECT set "BILI_ASSETS_PROJECT=%~dp0."
if not exist "%~dp0.venv\Scripts\python.exe" call "%~dp0setup.cmd"
if not exist "%~dp0.venv\Scripts\python.exe" exit /b 1
"%~dp0.venv\Scripts\python.exe" -X utf8 "%~dp0app\cli.py" %*
exit /b %errorlevel%
