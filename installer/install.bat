@echo off
setlocal
cd /d "%~dp0"
title DGRenameExterminator installer
echo.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set RC=%ERRORLEVEL%
echo.
if %RC% NEQ 0 (echo [FAILED] exit code %RC%) else (echo [DONE])
pause
exit /b %RC%