Write-Host "=== 系统时间同步工具 (控制台版) ===" -ForegroundColor Cyan
Write-Host ""

function Get-ServerTime {
    param([string]$Source = "baidu")
    $sources = @{
        "baidu"   = @{ Url = "https://www.baidu.com"; Name = "百度" }
        "taobao"  = @{ Url = "https://www.taobao.com"; Name = "淘宝" }
        "jd"      = @{ Url = "https://www.jd.com"; Name = "京东" }
        "qq"      = @{ Url = "https://www.qq.com"; Name = "腾讯" }
    }
    if (-not $sources.ContainsKey($Source)) { $Source = "baidu" }
    $src = $sources[$Source]
    try {
        $req = Invoke-WebRequest -Uri $src.Url -UseBasicParsing -TimeoutSec 10
        $ds = $req.Headers["Date"]
        if (-not $ds) { Write-Host "服务器未返回 Date 头" -ForegroundColor Red; return $null }
        $serverTime = [DateTime]::SpecifyKind([DateTime]::ParseExact($ds, "ddd, dd MMM yyyy HH:mm:ss 'GMT'", [System.Globalization.CultureInfo]::InvariantCulture), [DateTimeKind]::Utc).ToLocalTime()
        return $serverTime
    }
    catch {
        Write-Host "获取服务器时间失败: $($_.Exception.Message)" -ForegroundColor Red
        return $null
    }
}

function Test-AdminPrivilege {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

$hasAdmin = Test-AdminPrivilege
if ($hasAdmin) { Write-Host "[管理员权限] 已获取" -ForegroundColor Green } else { Write-Host "[管理员权限] 未获取 (修改时间需要管理员权限)" -ForegroundColor Yellow }
Write-Host ""

# 合理性上限：服务器时间与本机偏差超过 1 天即视为时间源不可信
$MaxSaneOffsetSeconds = 86400.0

$serverTime = Get-ServerTime -Source "baidu"
if ($null -eq $serverTime) { Write-Host "程序终止" -ForegroundColor Red; Read-Host "按回车退出"; exit 1 }

$systemTime = Get-Date
$diff = ($systemTime - $serverTime).TotalSeconds
$absDiff = [Math]::Abs($diff)

Write-Host "百度时间: $($serverTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))" -ForegroundColor Blue
Write-Host "系统时间: $($systemTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))" -ForegroundColor Gray
$diffColor = if ($absDiff -le 1) { "Green" } elseif ($absDiff -le 5) { "Yellow" } else { "Red" }
Write-Host "时间偏差: $([Math]::Round($absDiff, 3)) 秒" -ForegroundColor $diffColor
Write-Host ""

# 合理性校验：异常服务器时间（偏差 > 1 天）拒绝同步
if ($absDiff -gt $MaxSaneOffsetSeconds) {
    Write-Host "警告: 服务器时间与本机偏差超过 1 天，时间源不可信，已拒绝同步!" -ForegroundColor Red
    Write-Host "程序终止" -ForegroundColor Red
    Read-Host "按回车退出"
    exit 1
}

$threshold = 5
if ($absDiff -gt $threshold) {
    if (-not $hasAdmin) {
        Write-Host "时间偏差超过 $threshold 秒，但需要管理员权限才能同步" -ForegroundColor Red
    } else {
        Write-Host "正在同步系统时间..." -ForegroundColor Yellow
        try {
            Set-Date -Date $serverTime -ErrorAction Stop
            Write-Host "时间已同步成功!" -ForegroundColor Green
        } catch {
            Write-Host "同步失败: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
} else {
    Write-Host "时间偏差在可接受范围内，无需同步" -ForegroundColor Green
}

Write-Host ""
Read-Host "按回车退出"
