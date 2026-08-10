@echo off
title System Time Synchronization Tool
color 0A

:: Check admin rights
>nul 2>&1 "%SYSTEMROOT%\System32\cacls.exe" "%SYSTEMROOT%\System32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Requesting admin privileges...
    powershell -Command "Start-Process '%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe' -ArgumentList '-ExecutionPolicy Bypass', '-File', '%~dp0TimeSync_Menu.ps1' -Verb RunAs"
    exit /b
)

:: Run PowerShell menu
"%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe" -ExecutionPolicy Bypass -File "%~dp0TimeSync_Menu.ps1"
