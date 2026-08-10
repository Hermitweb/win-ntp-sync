
# Time Sync Tool - Simple Console Version
# No fancy GUI, works directly

Write-Host "=== Time Sync Tool ===" -ForegroundColor Cyan
Write-Host ""

# Get time from Baidu
try {
    Write-Host "Getting time from Baidu..." -ForegroundColor Yellow
    $req = Invoke-WebRequest -Uri "http://www.baidu.com" -UseBasicParsing -TimeoutSec 10
    $ds = $req.Headers["Date"]
    $serverTime = [DateTime]::SpecifyKind([DateTime]::ParseExact($ds, "ddd, dd MMM yyyy HH:mm:ss 'GMT'", [System.Globalization.CultureInfo]::InvariantCulture), [DateTimeKind]::Utc).ToLocalTime()
}
catch {
    Write-Host "Failed to get time: $_" -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

$systemTime = Get-Date
$diff = [Math]::Abs(($systemTime - $serverTime).TotalSeconds)

Write-Host ""
Write-Host "Baidu Time:  $($serverTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Blue
Write-Host "System Time: $($systemTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Gray
Write-Host "Difference:  $([Math]::Round($diff, 2)) seconds" -ForegroundColor $(if ($diff -le 5) { "Green" } else { "Red" })
Write-Host ""

# Check admin
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")

if ($diff -gt 5) {
    if (-not $isAdmin) {
        Write-Host "Need ADMIN RIGHTS to change time!" -ForegroundColor Red
        Write-Host "Please right-click and select 'Run as Administrator'" -ForegroundColor Yellow
    } else {
        Write-Host "Syncing time..." -ForegroundColor Yellow
        try {
            Set-Date $serverTime
            Write-Host "Time synced successfully!" -ForegroundColor Green
        }
        catch {
            Write-Host "Failed to sync time: $_" -ForegroundColor Red
        }
    }
} else {
    Write-Host "Time is okay, no sync needed." -ForegroundColor Green
}

Write-Host ""
Read-Host "Press Enter to exit"
