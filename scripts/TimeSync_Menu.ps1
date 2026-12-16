
function Show-Menu {
    cls
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host "     System Time Synchronization Tool" -ForegroundColor Cyan
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "1. Sync time with Baidu (HTTP method)"
    Write-Host "2. Sync time with NTP server"
    Write-Host "3. Check time difference only"
    Write-Host "4. Exit"
    Write-Host ""
}

function Get-ServerTime {
    try {
        $req = Invoke-WebRequest -Uri "https://www.baidu.com" -UseBasicParsing -TimeoutSec 10
        $dateHeader = $req.Headers["Date"]
        $serverTime = [DateTime]::SpecifyKind([DateTime]::ParseExact($dateHeader, "ddd, dd MMM yyyy HH:mm:ss 'GMT'", [System.Globalization.CultureInfo]::InvariantCulture), [DateTimeKind]::Utc).ToLocalTime()
        return $serverTime
    }
    catch {
        Write-Host "Error getting time: $_" -ForegroundColor Red
        return $null
    }
}

function Test-Admin {
    $currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

$isAdmin = Test-Admin
if ($isAdmin) {
    Write-Host "Running as Administrator" -ForegroundColor Green
}

do {
    Show-Menu
    
    if (-not $isAdmin) {
        Write-Host "WARNING: Not running as Administrator. Some features may not work." -ForegroundColor Yellow
    }
    
    $choice = Read-Host "Enter your choice [1-4]"
    
    switch ($choice) {
        "1" {
            Write-Host ""
            Write-Host "Getting time from Baidu..." -ForegroundColor Yellow
            $serverTime = Get-ServerTime
            
            if ($serverTime) {
                $systemTime = Get-Date
                $diff = [Math]::Abs(($systemTime - $serverTime).TotalSeconds)
                
                Write-Host "Server Time: $($serverTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Blue
                Write-Host "System Time: $($systemTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Gray
                $diffColor = if ($diff -le 5) { "Green" } else { "Red" }
                Write-Host "Difference: $([Math]::Round($diff, 2)) seconds" -ForegroundColor $diffColor
                
                if ($diff -gt 5) {
                    if ($isAdmin) {
                        Write-Host "Syncing time..." -ForegroundColor Yellow
                        Set-Date $serverTime
                        Write-Host "Sync successful!" -ForegroundColor Green
                    } else {
                        Write-Host "Need Administrator rights to sync!" -ForegroundColor Red
                    }
                } else {
                    Write-Host "Time is OK." -ForegroundColor Green
                }
            }
            Read-Host "Press Enter to continue"
        }
        
        "2" {
            Write-Host ""
            Write-Host "Syncing with NTP server..." -ForegroundColor Yellow
            
            if ($isAdmin) {
                try {
                    # net / w32tm 返回非零退出码时不会抛 PowerShell 异常，
                    # 必须逐条检查 $LASTEXITCODE，否则会"静默失败但提示成功"
                    net stop w32time | Out-Null
                    if ($LASTEXITCODE -ne 0) { throw "无法停止 w32time 服务 (exit $LASTEXITCODE)" }
                    w32tm /config /syncfromflags:manual /manualpeerlist:"time.windows.com,0x9 ntp.ntsc.ac.cn,0x9"
                    if ($LASTEXITCODE -ne 0) { throw "w32tm /config 失败 (exit $LASTEXITCODE)" }
                    w32tm /config /update
                    if ($LASTEXITCODE -ne 0) { throw "w32tm /update 失败 (exit $LASTEXITCODE)" }
                    net start w32time | Out-Null
                    if ($LASTEXITCODE -ne 0) { throw "无法启动 w32time 服务 (exit $LASTEXITCODE)" }
                    w32tm /resync /force
                    if ($LASTEXITCODE -ne 0) { throw "w32tm /resync 失败 (exit $LASTEXITCODE)" }
                    Write-Host "NTP sync completed!" -ForegroundColor Green
                }
                catch {
                    Write-Host "NTP sync failed: $_" -ForegroundColor Red
                }
            } else {
                Write-Host "Need Administrator rights for NTP sync!" -ForegroundColor Red
            }
            Read-Host "Press Enter to continue"
        }
        
        "3" {
            Write-Host ""
            Write-Host "Checking time difference..." -ForegroundColor Yellow
            $serverTime = Get-ServerTime
            
            if ($serverTime) {
                $systemTime = Get-Date
                $diff = [Math]::Abs(($systemTime - $serverTime).TotalSeconds)
                
                Write-Host "Server Time: $($serverTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Blue
                Write-Host "System Time: $($systemTime.ToString('yyyy-MM-dd HH:mm:ss'))" -ForegroundColor Gray
                $diffColor = if ($diff -le 5) { "Green" } else { "Red" }
                Write-Host "Difference: $([Math]::Round($diff, 2)) seconds" -ForegroundColor $diffColor
            }
            Read-Host "Press Enter to continue"
        }
        
        "4" {
            Write-Host "Exiting..." -ForegroundColor Cyan
            exit 0
        }
        
        default {
            Write-Host "Invalid choice! Please enter 1-4" -ForegroundColor Red
            Read-Host "Press Enter to continue"
        }
    }
} while ($true)
