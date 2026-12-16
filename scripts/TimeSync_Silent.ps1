# =============================================
#  TimeSync 静默同步脚本（无界面）
#  用途: 计划任务 / IT 批量部署 / 无人值守对时
#
#  用法:
#    powershell -ExecutionPolicy Bypass -File TimeSync_Silent.ps1
#    powershell -ExecutionPolicy Bypass -File TimeSync_Silent.ps1 -Source taobao -Threshold 10
#    powershell -ExecutionPolicy Bypass -File TimeSync_Silent.ps1 -Force
#
#  退出码:
#    0 = 成功（偏差在阈值内，或已同步完成）
#    1 = 获取服务器时间失败
#    2 = 偏差超过阈值但无管理员权限，未同步
# =============================================

param(
    [string]$Source = "baidu",        # 时间来源: baidu/taobao/jd/qq
    [int]$Threshold = 5,              # 同步阈值（秒）
    [switch]$Force                    # 强制同步（忽略阈值）
)

$ErrorActionPreference = "Stop"

$sources = @{
    "baidu"   = @{ Url = "https://www.baidu.com"; Name = "百度" }
    "taobao"  = @{ Url = "https://www.taobao.com"; Name = "淘宝" }
    "jd"      = @{ Url = "https://www.jd.com"; Name = "京东" }
    "qq"      = @{ Url = "https://www.qq.com"; Name = "腾讯" }
}
if (-not $sources.ContainsKey($Source)) { $Source = "baidu" }
$src = $sources[$Source]

function Test-AdminPrivilege {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# 合理性上限：服务器时间与本机偏差超过 1 天即视为时间源不可信
$MaxSaneOffsetSeconds = 86400.0

# 1. 获取服务器时间
try {
    $req = Invoke-WebRequest -Uri $src.Url -UseBasicParsing -TimeoutSec 10
    $ds = $req.Headers["Date"]
    if (-not $ds) { throw "服务器未返回 Date 头" }
    $serverTime = [DateTime]::SpecifyKind(
        [DateTime]::ParseExact($ds, "ddd, dd MMM yyyy HH:mm:ss 'GMT'", [System.Globalization.CultureInfo]::InvariantCulture),
        [DateTimeKind]::Utc).ToLocalTime()
}
catch {
    Write-Output "[TimeSync] 获取服务器时间失败 (来源: $($src.Name)): $($_.Exception.Message)"
    exit 1
}

# 2. 计算偏差
$systemTime = Get-Date
$diff = ($systemTime - $serverTime).TotalSeconds
$absDiff = [Math]::Abs($diff)

Write-Output "[TimeSync] 来源: $($src.Name)"
Write-Output "[TimeSync] 服务器时间: $($serverTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))"
Write-Output "[TimeSync] 系统时间:   $($systemTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))"
Write-Output "[TimeSync] 时间偏差:   $([Math]::Round($absDiff, 3)) 秒"

# 2.5 合理性校验：异常服务器时间（偏差 > 1 天）拒绝同步，并返回失败码
if ($absDiff -gt $MaxSaneOffsetSeconds) {
    Write-Output "[TimeSync] 警告: 服务器时间与本机偏差超过 1 天，时间源不可信，已拒绝同步!"
    exit 1
}

# 3. 判断是否需要同步
$needSync = $Force -or ($absDiff -gt $Threshold)
if (-not $needSync) {
    Write-Output "[TimeSync] 时间偏差在阈值 ($Threshold 秒) 内，无需同步"
    exit 0
}

# 4. 执行同步
if (-not (Test-AdminPrivilege)) {
    Write-Output "[TimeSync] 偏差 $([Math]::Round($absDiff, 3)) 秒超过阈值，但无管理员权限，未同步"
    exit 2
}

try {
    Set-Date -Date $serverTime -ErrorAction Stop
    Write-Output "[TimeSync] 同步完成: 偏差 $([Math]::Round($absDiff, 3)) 秒已修正"
    exit 0
}
catch {
    Write-Output "[TimeSync] 同步失败: $($_.Exception.Message)"
    exit 1
}
