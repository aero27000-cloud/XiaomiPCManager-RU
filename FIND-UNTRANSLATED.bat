@echo off
rem Scans installed Xiaomi PC Manager files and identifies untranslated Chinese strings.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\find_chinese.ps1"
if errorlevel 1 pause
pause
