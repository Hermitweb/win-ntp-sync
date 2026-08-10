@echo off
title Time Sync Tool (Admin)
color 0A

set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"

echo Requesting admin privileges...
"%PS%" -Command "Start-Process '%PS%' -ArgumentList '-NoExit', '-ExecutionPolicy Bypass', '-File', '%~dp0TimeSync.ps1' -Verb RunAs"

exit
