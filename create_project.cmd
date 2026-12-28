@echo off
setlocal DisableDelayedExpansion
set "result=1"
if not "%~2"=="" (
    echo Usage: create_project.cmd "Project name" ^(AGP_ prefix added automatically^)
    goto finish
)
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0create_project.ps1" -Name "%~1"
set "result=%errorlevel%"
:finish
"%~dp0tools\finish.cmd" %result%
