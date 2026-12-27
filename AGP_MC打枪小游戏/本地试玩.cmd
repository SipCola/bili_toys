@echo off
cd /d "%~dp0"
python -X utf8 preview_toy.py
if errorlevel 1 pause
