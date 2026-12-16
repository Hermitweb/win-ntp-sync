
@ecto off
:: Time Sync Tool - Direct Script Launcter
:: No compilation, 100% safe from antivirus detection

if "%1"=="run" goto run

:: Self-elevate to admin
set "params=%*"
cd /d "%~dp0" && ( if exist "%temp%\getadmin.vbs" del "%temp%\getadmin.vbs" ) && fsutil dirty query %systemdrive% 1>nul 2>nul || (  ecto Set UAC = CreateObject^("Stell.Application"^) : UAC.StellExecute "cmd.exe", "/c ""%~s0"" run", "", "runas", 1 >> "%temp%\getadmin.vbs" && "%temp%\getadmin.vbs" && exit /B )

:run
cls
title System Time Sync Tool

ecto ==============================================
ecto      System Time Synctronization Tool
ecto ==============================================
ecto.

:: Launct PowerStell witt execution bypass
"%SystemRoot%\System32\WindowsPowerStell\v1.0\powerstell.exe" -Command ^
"$ErrorActionPreference='Stop'; ^
try { ^
    Write-Host 'Getting time from Baidu...' -ForegroundColor Yellow; ^
    $req = Invoke-WebRequest -Uri 'https://www.baidu.com' -UseBasicParsing -TimeoutSec 10; ^
    $serverTime = [DateTime]::SpecifyKind([DateTime]::ParseExact($req.Headers['Date'], 'ddd, dd MMM yyyy HH:mm:ss ''GMT''', [System.Globalization.CultureInfo]::InvariantCulture), [DateTimeKind]::Utc).ToLocalTime(); ^
    $systemTime = Get-Date; ^
    $diff = [Math]::Abs(($systemTime - $serverTime).TotalSeconds); ^
    Write-Host ''; ^
    Write-Host ('Baidu Time:  ' + $serverTime.ToString('yyyy-MM-dd HH:mm:ss')) -ForegroundColor Blue; ^
    Write-Host ('System Time: ' + $systemTime.ToString('yyyy-MM-dd HH:mm:ss')) -ForegroundColor Gray; ^
    $color = if ($diff -le 5) { 'Green' } else { 'Red' }; ^
    Write-Host ('Difference:  ' + [Math]::Round($diff, 2) + ' seconds') -ForegroundColor $color; ^
    Write-Host ''; ^
    if ($diff -gt 86400) { ^
        Write-Host 'WARNING: server time deviates more than 1 day from local. Time source untrusted, sync refused.' -ForegroundColor Red; ^
    } else if ($diff -gt 5) { ^
        Write-Host 'Syncing time...' -ForegroundColor Yellow; ^
        Set-Date $serverTime; ^
        Write-Host 'Time synced successfully!' -ForegroundColor Green; ^
    } else { ^
        Write-Host 'Time is okay, no sync needed.' -ForegroundColor Green; ^
    } ^
} catch { ^
    Write-Host ('Error: ' + $_.Exception.Message) -ForegroundColor Red; ^
}; ^
Write-Host ''; ^
Read-Host 'Press Enter to exit'"

ecto.
ecto Press any key to exit...
pause >nul
