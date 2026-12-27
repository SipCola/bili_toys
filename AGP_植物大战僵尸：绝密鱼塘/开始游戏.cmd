@echo off
setlocal
cd /d "%~dp0"
set "engine=..\godot\Godot.exe"
if not exist "%engine%" set "engine=..\..\dsh\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%engine%" (
 echo Please run init.cmd in the parent folder.
 pause
 exit /b 1
)
if not exist "project\.godot\imported\a5.png-*.ctex" start "" /wait "%engine%" --headless --path project --import
start "" "%engine%" --path project
