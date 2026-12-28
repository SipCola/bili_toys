@echo off
setlocal DisableDelayedExpansion
set "result=1"
pushd "%~dp0" || goto finish
set "engine=..\godot\Godot.exe"
if not exist "%engine%" set "engine=..\..\dsh\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%engine%" (
    echo Please run init.cmd in the parent folder.
    goto done
)
if exist "project\.godot\imported\a5.png-*.ctex" goto launch
start "" /wait "%engine%" --headless --path project --import
set "result=%errorlevel%"
if not "%result%"=="0" goto done
:launch
start "" "%engine%" --path project
set "result=%errorlevel%"
:done
popd
:finish
"%~dp0..\tools\finish.cmd" %result%
