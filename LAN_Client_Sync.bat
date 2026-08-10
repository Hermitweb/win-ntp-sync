@echo off
title LAN Time Sync Client
color 0A

echo ==============================================
echo     LAN Time Sync Tool
echo ==============================================
echo.

set /p "SERVER=Enter the time server computer name or IP: "

if "%SERVER%"=="" (
    echo No server specified!
    exit /b 1
)

echo.
echo Syncing time from %SERVER%...
echo.

w32tm /resync /computer:%SERVER% /force

if %errorlevel% equ 0 (
    echo.
    echo ==============================================
    echo     SUCCESS!
    echo ==============================================
    echo Time synced successfully!
    echo Current time: %DATE% %TIME%
    echo.
    echo Other PCs can sync using:
    echo   w32tm /resync /computer:%SERVER%
) else (
    echo.
    echo ==============================================
    echo     ERROR!
    echo ==============================================
    echo Sync failed! Make sure:
    echo   1. The server PC is running
    echo   2. Windows Time service is enabled on server
    echo   3. Firewall allows UDP port 123
    echo   4. Use same network (LAN)
)

echo.
pause
