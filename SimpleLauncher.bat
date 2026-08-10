@echo off
title Time Sync Tool
color 0A

REM Simple launcher without Chinese characters to avoid encoding issues

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

echo Starting Time Sync Tool...
echo.

"%PS%" -NoExit -ExecutionPolicy Bypass -File "%~dp0TimeSync.ps1"

pause
