@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\launch-coop.ps1" %*
if errorlevel 1 (
    echo.
    echo Co-op exited with a warning or crash. Check the logs\ folder for the full crash report.
    pause
)
exit /b %errorlevel%
