@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "result=1"
pushd "%~dp0" || goto report
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File ".\tools\shortcuts.ps1"
if not "%errorlevel%"=="0" goto finish
if /i "%~1"=="--icons" goto done
if not exist "godot\Godot.exe" goto engine
if exist "godot\Godot_console.exe" goto library
:engine
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File ".\godot\install.ps1"
if not "%errorlevel%"=="0" goto finish
:library
call ".\assets_library\setup.cmd" --no-pause
if not "%errorlevel%"=="0" goto finish
:done
set "result=0"
:finish
popd
:report
if "%result%"=="0" (
    echo Setup complete.
) else (
    echo Setup failed. Check the error above and retry.
)
"%~dp0tools\finish.cmd" %result%
