@echo off
title Build TimeSync C# Version
color 0A

echo ==============================================
echo      Building TimeSync C# Version
echo ==============================================
echo.

:: Go to project root (this script is in tools\)
cd /d "%~dp0.."

:: Find csc compiler
set "CSC="
if exist "%SystemRoot%\Microsoft.NET\Framework\v4.0.30319\csc.exe" set "CSC=%SystemRoot%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if exist "%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe" set "CSC=%SystemRoot%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"

if not defined CSC (
    echo ERROR: csc.exe not found!
    pause
    exit /b 1
)

echo Found csc.exe: %CSC%
echo.

echo Compiling src\TimeSync.cs (with icon)...
"%CSC%" /target:winexe /out:TimeSync_CSharp.exe /optimize+ /win32icon:TimeSync.ico src\TimeSync.cs

if %errorlevel% equ 0 (
    echo.
    echo SUCCESS! TimeSync_CSharp.exe created successfully.
) else (
    echo.
    echo ERROR: Compilation failed!
)

echo.
pause
