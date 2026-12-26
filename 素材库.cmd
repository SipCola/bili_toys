@echo off
setlocal
pushd "%~dp0assets_library" || exit /b 1
if not exist ".venv\Scripts\python.exe" call setup.cmd || goto failed
.venv\Scripts\python.exe -X utf8 app\server.py
if errorlevel 1 goto failed
popd
exit /b 0
:failed
popd
pause
exit /b 1
