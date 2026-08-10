@echo off
title System Time Synchronization Tool
color 0A

:: Check admin rights
>nul 2>&1 "%SYSTEMROOT%\System32\cacls.exe" "%SYSTEMROOT%\System32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Requesting admin privileges...
    set "SCRIPT=%~dp0scripts\TimeSync_Menu.ps1"
    powershell -Command "Start-Process -FilePath '%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe' -ArgumentList '-ExecutionPolicy Bypass -File ""%SCRIPT%""' -Verb RunAs"
    exit /b
)

:: Run PowerShell menu
"%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe" -ExecutionPolicy Bypass -File "%~dp0scripts\TimeSync_Menu.ps1"
