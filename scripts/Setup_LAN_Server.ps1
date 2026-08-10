# =============================================
#  Setup LAN Time Server (PowerShell version)
#  将本机配置为局域网时间服务器 (NTP)
# =============================================

$ErrorActionPreference = "Stop"

function Test-AdminPrivilege {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-AdminPrivilege)) {
    Write-Host "需要管理员权限，正在重新以管理员身份启动..." -ForegroundColor Yellow
    $self = $MyInvocation.MyCommand.Path
    Start-Process -FilePath "powershell.exe" `
        -ArgumentList "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "`"$self`"" `
        -Verb RunAs
    exit
}

Write-Host "=== 局域网时间服务器配置 ===" -ForegroundColor Cyan
Write-Host "计算机名: $env:COMPUTERNAME" -ForegroundColor Blue
Write-Host ""

$regParams = "HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\Parameters"
$regConfig = "HKLM:\SYSTEM\CurrentControlSet\Services\W32Time\Config"

try {
    # 1. 停止 Windows Time 服务
    Write-Host "[1/5] 停止 Windows Time 服务..." -ForegroundColor Yellow
    Stop-Service -Name w32time -Force -ErrorAction SilentlyContinue

    # 2. 配置为 NTP 客户端，指定上游时间源
    Write-Host "[2/5] 配置上游时间源..." -ForegroundColor Yellow
    Set-ItemProperty -Path $regParams -Name "Type" -Value "NTP" -Type String
    Set-ItemProperty -Path $regParams -Name "NtpServer" -Value "time.windows.com,0x9 ntp.ntsc.ac.cn,0x9" -Type String

    # 3. 配置为可靠时间源 (AnnounceFlags=5: 本地时钟可作为时间源广播)
    Write-Host "[3/5] 配置为可靠时间源..." -ForegroundColor Yellow
    Set-ItemProperty -Path $regConfig -Name "AnnounceFlags" -Value 5 -Type DWord

    # 4. 开放防火墙 UDP 123 端口 (允许局域网客户端访问)
    Write-Host "[4/5] 开放防火墙 UDP 123 端口..." -ForegroundColor Yellow
    netsh advfirewall firewall delete rule name="TimeSync NTP 123" > $null 2>&1
    netsh advfirewall firewall add rule name="TimeSync NTP 123" dir=in action=allow protocol=UDP localport=123
    if ($LASTEXITCODE -ne 0) {
        Write-Host "警告: 防火墙规则添加失败，请手动开放 UDP 123 端口" -ForegroundColor Yellow
    } else {
        Write-Host "防火墙规则已添加" -ForegroundColor Green
    }

    # 5. 启动 Windows Time 服务
    Write-Host "[5/5] 启动 Windows Time 服务..." -ForegroundColor Yellow
    Start-Service -Name w32time
    w32tm /config /update
    w32tm /resync /nowait

    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host "    配置完成！本机已成为局域网时间服务器" -ForegroundColor Green
    Write-Host "==============================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "计算机名: $env:COMPUTERNAME" -ForegroundColor Blue
    Write-Host ""
    Write-Host "在其他电脑上同步时间，运行:" -ForegroundColor White
    Write-Host "  w32tm /resync /computer:$env:COMPUTERNAME" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "或使用本项目的 LAN_Client_Sync.bat" -ForegroundColor White
}
catch {
    Write-Host "配置失败: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "请检查 Windows Time 服务状态: sc query w32time" -ForegroundColor Yellow
}

Write-Host ""
Read-Host "按回车退出"
