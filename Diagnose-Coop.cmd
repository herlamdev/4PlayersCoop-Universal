@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\launch-coop.ps1" -Diagnose
echo.
pause
