@echo off
title System Time Synchronization Tool
color 0A

set "PS=%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe"

:: Check admin rights
>nul 2>&1 "%SYSTEMROOT%\System32\cacls.exe" "%SYSTEMROOT%\System32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Requesting admin privileges...
    set "SCRIPT=%~dp0TimeSync_Menu.ps1"
    powershell -Command "Start-Process -FilePath '%PS%' -ArgumentList '-ExecutionPolicy Bypass -File ""%SCRIPT%""' -Verb RunAs"
    exit /b
)

:: Already admin, run directly
"%PS%" -ExecutionPolicy Bypass -File "%~dp0TimeSync_Menu.ps1"
