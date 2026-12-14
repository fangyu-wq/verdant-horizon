@echo off
python -B -u -X utf8 "%~dp0tools\web_preview.py"
if errorlevel 1 pause
