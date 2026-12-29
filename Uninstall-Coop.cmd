@echo off
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install-coop.ps1" -Uninstall %*
echo.
pause
exit /b %errorlevel%
