@echo off
setlocal DisableDelayedExpansion
set "result=1"
pushd "%~dp0" || goto finish
where uv.exe >nul 2>&1
if errorlevel 1 goto pip
if not exist ".venv\Scripts\python.exe" uv venv --python 3.13 .venv || goto failed
uv pip install --python .venv\Scripts\python.exe -r requirements.txt || goto failed
goto model
:pip
if not exist ".venv\Scripts\python.exe" python -m venv .venv || goto failed
.venv\Scripts\python.exe -m pip install -r requirements.txt || goto failed
:model
.venv\Scripts\python.exe -X utf8 app\embeddings.py || goto failed
set "result=0"
goto done
:failed
echo Setup failed. Check Python 3.13 and the network.
:done
popd
:finish
if /i "%~1"=="--no-pause" exit /b %result%
"%~dp0..\tools\finish.cmd" %result%
