@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File ".\tools\shortcuts.ps1"
if errorlevel 1 goto failed
if /i "%~1"=="--icons" goto done
if not exist "godot\Godot.exe" goto engine
if exist "godot\Godot_console.exe" goto library
:engine
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File ".\godot\install.ps1"
if errorlevel 1 goto failed
:library
call ".\assets_library\setup.cmd"
if errorlevel 1 goto failed
:done
echo Setup complete.
popd
if "%~1"=="" pause
exit /b 0
:failed
echo Setup failed. Check the error above and retry.
popd
if "%~1"=="" pause
exit /b 1
