@echo off
setlocal DisableDelayedExpansion
set "result=1"
pushd "%~dp0assets_library" || goto finish
if not exist ".venv\Scripts\python.exe" (
    call setup.cmd --no-pause
    if errorlevel 1 goto done
)
.venv\Scripts\python.exe -X utf8 app\server.py
set "result=%errorlevel%"
:done
popd
:finish
"%~dp0tools\finish.cmd" %result%
