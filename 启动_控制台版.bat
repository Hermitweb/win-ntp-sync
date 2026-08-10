@echo off
title 系统时间同步工具 (控制台版)
color 0A
set PS=%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe
>nul 2>&1 "%SYSTEMROOT%\System32\cacls.exe" "%SYSTEMROOT%\System32\config\system"
if '%errorlevel%' NEQ '0' (
    echo 正在请求管理员权限...
    set "SCRIPT=%~dp0scripts\TimeSync_Console.ps1"
    "%PS%" -Command "Start-Process -FilePath '%PS%' -ArgumentList '-ExecutionPolicy Bypass -File ""%SCRIPT%""' -Verb RunAs"
    exit /b
) else (
    "%PS%" -ExecutionPolicy Bypass -File "%~dp0scripts\TimeSync_Console.ps1"
)
