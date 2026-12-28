@echo off
setlocal DisableDelayedExpansion
set "result=1"
if not defined BILI_ASSETS_PROJECT set "BILI_ASSETS_PROJECT=%~dp0."
if not exist "%~dp0.venv\Scripts\python.exe" (
    call "%~dp0setup.cmd" --no-pause
    if errorlevel 1 goto finish
)
if not exist "%~dp0.venv\Scripts\python.exe" goto finish
"%~dp0.venv\Scripts\python.exe" -X utf8 "%~dp0app\cli.py" %*
set "result=%errorlevel%"
:finish
"%~dp0..\tools\finish.cmd" %result%
