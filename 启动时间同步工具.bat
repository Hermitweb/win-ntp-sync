@echo off
title TimeSync Launcher
color 0B
chcp 65001 >nul
set PS=%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe
>nul 2>&1 "%SYSTEMROOT%\System32\cacls.exe" "%SYSTEMROOT%\System32\config\system"
if '%errorlevel%' NEQ '0' (
    echo Requesting administrator privileges...
    echo Please click "Yes" in the UAC dialog
    set "SCRIPT=%~dp0TimeSync.ps1"
    "%PS%" -Command "Start-Process -FilePath '%PS%' -ArgumentList '-ExecutionPolicy Bypass -File ""%SCRIPT%""' -Verb RunAs"
    exit /b
) else (
    echo Admin privileges granted, launching...
    "%PS%" -NoExit -ExecutionPolicy Bypass -File "%~dp0TimeSync.ps1"
)
pause
