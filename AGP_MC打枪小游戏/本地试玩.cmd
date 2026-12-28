@echo off
setlocal DisableDelayedExpansion
set "result=1"
pushd "%~dp0" || goto finish
python -X utf8 preview_toy.py
set "result=%errorlevel%"
popd
:finish
"%~dp0..\tools\finish.cmd" %result%
