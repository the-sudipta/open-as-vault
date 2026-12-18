@echo off
setlocal
title Open as Vault for Obsidian - Installer

if not exist "%~dp0scripts\install.ps1" (
    echo.
    echo    [X] The "scripts" folder is missing.
    echo        Please extract the whole zip file first, then run Install.bat again.
    echo.
    pause
    exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install.ps1" %*
set "EXITCODE=%ERRORLEVEL%"

echo.
if not "%OAV_NO_PAUSE%"=="1" pause
exit /b %EXITCODE%
