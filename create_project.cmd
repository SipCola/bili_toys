@echo off
setlocal DisableDelayedExpansion
if not "%~2"=="" (
    echo Usage: create_project.cmd "Project name" ^(AGP_ prefix added automatically^)
    exit /b 1
)
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0create_project.ps1" -Name "%~1"
set "result=%errorlevel%"
if "%~1"=="" pause
exit /b %result%
