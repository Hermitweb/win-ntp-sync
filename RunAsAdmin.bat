@echo off
title Time Sync Tool (Admin)
color 0A

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

echo Requesting admin privileges...
set "SCRIPT=%~dp0TimeSync.ps1"
"%PS%" -Command "Start-Process -FilePath '%PS%' -ArgumentList '-ExecutionPolicy Bypass -File ""%SCRIPT%""' -Verb RunAs"

exit
