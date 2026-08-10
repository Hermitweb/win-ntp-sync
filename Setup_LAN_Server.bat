@echo off
title LAN Time Server Setup
color 0A

echo ==============================================
echo     LAN Time Server Setup Tool
echo ==============================================
echo.

set "PS=%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe"

:: Check admin rights
>nul 2>&1 "%SYSTEMROOT%\System32\cacls.exe" "%SYSTEMROOT%\System32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Requesting admin privileges...
    set "SCRIPT=%~dp0scripts\Setup_LAN_Server.ps1"
    "%PS%" -Command "Start-Process -FilePath '%PS%' -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File ""%SCRIPT%""' -Verb RunAs"
    exit /b
)

:: Already admin, run directly
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Setup_LAN_Server.ps1"
