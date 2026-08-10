@echo off
title 系统时间同步工具 - 启动器
color 0B
set PS=%SYSTEMROOT%\System32\WindowsPowerShell\v1.0\powershell.exe
>nul 2>&1 "%SYSTEMROOT%\System32\cacls.exe" "%SYSTEMROOT%\System32\config\system"
if '%errorlevel%' NEQ '0' (
    echo 正在请求管理员权限...
    echo 请在弹出的UAC对话框中点击"是"
    set "SCRIPT=%~dp0TimeSync.ps1"
    "%PS%" -Command "Start-Process -FilePath '%PS%' -ArgumentList '-ExecutionPolicy Bypass -File ""%SCRIPT%""' -Verb RunAs"
    exit /b
) else (
    echo 已获得管理员权限，正在启动...
    "%PS%" -NoExit -ExecutionPolicy Bypass -File "%~dp0TimeSync.ps1"
)
pause
