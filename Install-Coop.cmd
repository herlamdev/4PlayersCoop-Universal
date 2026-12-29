@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install-coop.ps1" %*
if errorlevel 1 (
    echo.
    echo Installer exited with a warning or error. See details above.
    pause
    exit /b %errorlevel%
)
echo.
pause
exit /b 0
