Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

try {
    [System.Windows.Forms.Application]::EnableVisualStyles()

    $script:isSyncing = $false
    $script:autoSyncTimer = $null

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
            if (-not $ds) { return @{ Success = $false; Error = "服务器未返回 Date 头"; Source = $src.Name } }
            $serverTime = [DateTime]::SpecifyKind([DateTime]::ParseExact($ds, "ddd, dd MMM yyyy HH:mm:ss 'GMT'", [System.Globalization.CultureInfo]::InvariantCulture), [DateTimeKind]::Utc).ToLocalTime()
            return @{ Success = $true; ServerTime = $serverTime; Source = $src.Name }
        }
        catch { return @{ Success = $false; Error = $_.Exception.Message; Source = $src.Name } }
    }

    function Set-SystemTime {
        param([DateTime]$NewTime)
        try {
            [void](Set-Date -Date $NewTime -ErrorAction Stop)
            return @{ Success = $true }
        }
        catch { return @{ Success = $false; Error = $_.Exception.Message } }
    }

    function Test-AdminPrivilege {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($identity)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    }

    # 合理性上限：服务器时间与本机偏差超过 1 天即视为时间源不可信
    $script:MaxSaneOffsetSeconds = 86400.0

    # 判断服务器时间是否可信（拒绝异常 Date 头，防止把系统时间拉到离谱值）
    function Test-SaneTime {
        param([DateTime]$ServerTime)
        $diff = [Math]::Abs(((Get-Date) - $ServerTime).TotalSeconds)
        return ($diff -le $script:MaxSaneOffsetSeconds)
    }

    function Write-Log {
        param([string]$Message, [string]$Type = "Info")
        if (-not $script:txtLog) { return }
        $timestamp = Get-Date -Format "HH:mm:ss"
        $prefix = switch ($Type) { "Info" { "[信息]" } "Success" { "[成功]" } "Warning" { "[警告]" } "Error" { "[错误]" } default { "[信息]" } }
        $line = "[$timestamp] $prefix $Message`r`n"
        $script:txtLog.AppendText($line)
        $script:txtLog.SelectionStart = $script:txtLog.Text.Length
        $script:txtLog.ScrollToCaret()
    }

    function Update-TimeDisplay {
        param([DateTime]$SystemTime, [DateTime]$ServerTime, [double]$DiffSeconds, [string]$SourceName)
        if (-not $script:lblSystemTime -or -not $script:lblServerTime) { return }
        $script:lblSystemTime.Text = $SystemTime.ToString("yyyy-MM-dd HH:mm:ss.fff")
        $script:lblServerTime.Text = $ServerTime.ToString("yyyy-MM-dd HH:mm:ss.fff")
        $script:lblSource.Text = "时间来源: $SourceName"
        $absDiff = [Math]::Abs($DiffSeconds)
        $script:lblDiff.Text = "$([Math]::Round($absDiff, 3)) 秒"
        if ($absDiff -le 1) {
            $script:lblDiff.ForeColor = [System.Drawing.Color]::FromArgb(46, 139, 87)
            $script:lblStatus.Text = "● 时间正常"
            $script:lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(46, 139, 87)
            $script:pbDiff.Value = [Math]::Min([int]$absDiff, 100)
        } elseif ($absDiff -le 5) {
            $script:lblDiff.ForeColor = [System.Drawing.Color]::FromArgb(255, 165, 0)
            $script:lblStatus.Text = "● 轻微偏差"
            $script:lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(255, 165, 0)
            $script:pbDiff.Value = [Math]::Min([int]$absDiff, 100)
        } else {
            $script:lblDiff.ForeColor = [System.Drawing.Color]::FromArgb(220, 20, 60)
            $script:lblStatus.Text = "● 偏差较大"
            $script:lblStatus.ForeColor = [System.Drawing.Color]::FromArgb(220, 20, 60)
            $script:pbDiff.Value = [Math]::Min([int]$absDiff, 100)
        }
    }

    function Invoke-TimeSync {
        param([bool]$AutoSync = $false)
        if ($script:isSyncing -or -not $script:btnSync) { return }
        $script:isSyncing = $true
        $source = $script:cmbSource.SelectedItem
        $sourceKey = switch ($source) { "百度" { "baidu" } "淘宝" { "taobao" } "京东" { "jd" } "腾讯" { "qq" } default { "baidu" } }
        $script:btnSync.Enabled = $false
        $script:btnSync.Text = "同步中..."
        if ($AutoSync) { Write-Log "自动同步开始 (来源: $source)..."; } else { Write-Log "开始获取服务器时间 (来源: $source)..."; }
        $result = Get-ServerTime -Source $sourceKey
        if ($result.Success) {
            $serverTime = $result.ServerTime
            $systemTime = Get-Date
            $diff = ($systemTime - $serverTime).TotalSeconds
            $absDiff = [Math]::Abs($diff)
            Update-TimeDisplay -SystemTime $systemTime -ServerTime $serverTime -DiffSeconds $diff -SourceName $result.Source
            Write-Log "服务器时间: $($serverTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))"
            Write-Log "系统时间:   $($systemTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))"
            Write-Log "时间偏差:   $([Math]::Round($absDiff, 3)) 秒"
            # 合理性校验：异常服务器时间（偏差 > 1 天）拒绝同步
            if (-not (Test-SaneTime -ServerTime $serverTime)) {
                Write-Log "警告: 服务器时间与本机偏差超过 1 天，时间源不可信，已拒绝同步!" "Error"
                $script:btnSync.Enabled = $true
                $script:btnSync.Text = "立即同步"
                $script:isSyncing = $false
                return
            }
            $threshold = [int]$script:numThreshold.Value
            if ($absDiff -gt $threshold) {
                if (-not (Test-AdminPrivilege)) {
                    Write-Log "需要管理员权限才能修改系统时间!" "Error"
                    Write-Log "请以管理员身份重新运行本工具" "Warning"
                } else {
                    $setResult = Set-SystemTime -NewTime $serverTime
                    if ($setResult.Success) {
                        Write-Log "系统时间已同步! 偏差 $([Math]::Round($absDiff, 3)) 秒已修正" "Success"
                    } else {
                        Write-Log "时间同步失败: $($setResult.Error)" "Error"
                    }
                }
            } else { Write-Log "时间偏差在阈值 ($threshold 秒) 内，无需同步" "Info"; }
        } else { Write-Log "获取服务器时间失败: $($result.Error)" "Error"; }
        $script:btnSync.Enabled = $true
        $script:btnSync.Text = "立即同步"
        $script:isSyncing = $false
    }

    function Invoke-CheckOnly {
        # 仅检测时间偏差，不修改系统时间（供 [仅检测] 按钮和启动时自动检测使用）
        if ($script:isSyncing -or -not $script:txtLog) { return }
        $source = $script:cmbSource.SelectedItem
        $sourceKey = switch ($source) { "百度" { "baidu" } "淘宝" { "taobao" } "京东" { "jd" } "腾讯" { "qq" } default { "baidu" } }
        Write-Log "检测时间偏差 (来源: $source)..."
        $result = Get-ServerTime -Source $sourceKey
        if ($result.Success) {
            $systemTime = Get-Date
            $diff = ($systemTime - $result.ServerTime).TotalSeconds
            Update-TimeDisplay -SystemTime $systemTime -ServerTime $result.ServerTime -DiffSeconds $diff -SourceName $result.Source
            Write-Log "检测完成: 偏差 $([Math]::Round([Math]::Abs($diff), 3)) 秒"
        } else { Write-Log "检测失败: $($result.Error)" "Error" }
    }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = "系统时间同步工具"
    $form.Size = New-Object System.Drawing.Size(520, 580)
    $form.StartPosition = "CenterScreen"
    $form.FormBorderStyle = "FixedSingle"
    $form.MaximizeBox = $false
    $form.BackColor = [System.Drawing.Color]::FromArgb(245, 245, 250)

    $headerPanel = New-Object System.Windows.Forms.Panel
    $headerPanel.Size = New-Object System.Drawing.Size(520, 60)
    $headerPanel.Location = New-Object System.Drawing.Point(0, 0)
    $headerPanel.BackColor = [System.Drawing.Color]::FromArgb(41, 98, 255)
    $headerPanel.Dock = "Top"
    $headerLabel = New-Object System.Windows.Forms.Label
    $headerLabel.Text = "系统时间同步工具"
    $headerLabel.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 16, [System.Drawing.FontStyle]::Bold)
    $headerLabel.ForeColor = [System.Drawing.Color]::White
    $headerLabel.AutoSize = $false
    $headerLabel.Size = New-Object System.Drawing.Size(520, 60)
    $headerLabel.TextAlign = "MiddleCenter"
    $headerPanel.Controls.Add($headerLabel)
    $form.Controls.Add($headerPanel)

    $mainPanel = New-Object System.Windows.Forms.Panel
    $mainPanel.Location = New-Object System.Drawing.Point(15, 70)
    $mainPanel.Size = New-Object System.Drawing.Size(474, 460)
    $mainPanel.BackColor = [System.Drawing.Color]::Transparent

    $y = 0
    $cardTime = New-Object System.Windows.Forms.GroupBox
    $cardTime.Text = "时间信息"
    $cardTime.Size = New-Object System.Drawing.Size(474, 175)
    $cardTime.Location = New-Object System.Drawing.Point(0, $y)
    $cardTime.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $lblSysLabel = New-Object System.Windows.Forms.Label
    $lblSysLabel.Text = "系统时间:"
    $lblSysLabel.Location = New-Object System.Drawing.Point(15, 28)
    $lblSysLabel.Size = New-Object System.Drawing.Size(80, 22)
    $lblSysLabel.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $cardTime.Controls.Add($lblSysLabel)
    $script:lblSystemTime = New-Object System.Windows.Forms.Label
    $script:lblSystemTime.Text = "--"
    $script:lblSystemTime.Location = New-Object System.Drawing.Point(100, 28)
    $script:lblSystemTime.Size = New-Object System.Drawing.Size(350, 22)
    $script:lblSystemTime.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
    $script:lblSystemTime.ForeColor = [System.Drawing.Color]::FromArgb(51, 51, 51)
    $cardTime.Controls.Add($script:lblSystemTime)
    $lblSrvLabel = New-Object System.Windows.Forms.Label
    $lblSrvLabel.Text = "服务器时间:"
    $lblSrvLabel.Location = New-Object System.Drawing.Point(15, 58)
    $lblSrvLabel.Size = New-Object System.Drawing.Size(80, 22)
    $lblSrvLabel.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $cardTime.Controls.Add($lblSrvLabel)
    $script:lblServerTime = New-Object System.Windows.Forms.Label
    $script:lblServerTime.Text = "--"
    $script:lblServerTime.Location = New-Object System.Drawing.Point(100, 58)
    $script:lblServerTime.Size = New-Object System.Drawing.Size(350, 22)
    $script:lblServerTime.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
    $script:lblServerTime.ForeColor = [System.Drawing.Color]::FromArgb(41, 98, 255)
    $cardTime.Controls.Add($script:lblServerTime)
    $lblDiffLabel = New-Object System.Windows.Forms.Label
    $lblDiffLabel.Text = "时间偏差:"
    $lblDiffLabel.Location = New-Object System.Drawing.Point(15, 88)
    $lblDiffLabel.Size = New-Object System.Drawing.Size(80, 22)
    $lblDiffLabel.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $cardTime.Controls.Add($lblDiffLabel)
    $script:lblDiff = New-Object System.Windows.Forms.Label
    $script:lblDiff.Text = "--"
    $script:lblDiff.Location = New-Object System.Drawing.Point(100, 88)
    $script:lblDiff.Size = New-Object System.Drawing.Size(200, 22)
    $script:lblDiff.Font = New-Object System.Drawing.Font("Consolas", 10, [System.Drawing.FontStyle]::Bold)
    $cardTime.Controls.Add($script:lblDiff)
    $script:lblStatus = New-Object System.Windows.Forms.Label
    $script:lblStatus.Text = "● 未检测"
    $script:lblStatus.Location = New-Object System.Drawing.Point(310, 88)
    $script:lblStatus.Size = New-Object System.Drawing.Size(140, 22)
    $script:lblStatus.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9, [System.Drawing.FontStyle]::Bold)
    $script:lblStatus.ForeColor = [System.Drawing.Color]::Gray
    $cardTime.Controls.Add($script:lblStatus)
    $script:lblSource = New-Object System.Windows.Forms.Label
    $script:lblSource.Text = "时间来源: --"
    $script:lblSource.Location = New-Object System.Drawing.Point(15, 118)
    $script:lblSource.Size = New-Object System.Drawing.Size(200, 22)
    $script:lblSource.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 8)
    $script:lblSource.ForeColor = [System.Drawing.Color]::Gray
    $cardTime.Controls.Add($script:lblSource)
    $script:pbDiff = New-Object System.Windows.Forms.ProgressBar
    $script:pbDiff.Location = New-Object System.Drawing.Point(15, 145)
    $script:pbDiff.Size = New-Object System.Drawing.Size(440, 16)
    $script:pbDiff.Style = "Continuous"
    $script:pbDiff.Maximum = 100
    $script:pbDiff.Value = 0
    $cardTime.Controls.Add($script:pbDiff)
    $mainPanel.Controls.Add($cardTime)

    $y += 185

    $cardCtrl = New-Object System.Windows.Forms.GroupBox
    $cardCtrl.Text = "同步设置"
    $cardCtrl.Size = New-Object System.Drawing.Size(474, 95)
    $cardCtrl.Location = New-Object System.Drawing.Point(0, $y)
    $cardCtrl.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $lblSourceSelect = New-Object System.Windows.Forms.Label
    $lblSourceSelect.Text = "时间来源:"
    $lblSourceSelect.Location = New-Object System.Drawing.Point(15, 25)
    $lblSourceSelect.Size = New-Object System.Drawing.Size(70, 22)
    $lblSourceSelect.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $cardCtrl.Controls.Add($lblSourceSelect)
    $script:cmbSource = New-Object System.Windows.Forms.ComboBox
    $script:cmbSource.Items.AddRange(@("百度", "淘宝", "京东", "腾讯"))
    $script:cmbSource.SelectedIndex = 0
    $script:cmbSource.Location = New-Object System.Drawing.Point(90, 22)
    $script:cmbSource.Size = New-Object System.Drawing.Size(120, 25)
    $script:cmbSource.DropDownStyle = "DropDownList"
    $script:cmbSource.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $cardCtrl.Controls.Add($script:cmbSource)
    $lblThreshold = New-Object System.Windows.Forms.Label
    $lblThreshold.Text = "同步阈值(秒):"
    $lblThreshold.Location = New-Object System.Drawing.Point(230, 25)
    $lblThreshold.Size = New-Object System.Drawing.Size(95, 22)
    $lblThreshold.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $cardCtrl.Controls.Add($lblThreshold)
    $script:numThreshold = New-Object System.Windows.Forms.NumericUpDown
    $script:numThreshold.Location = New-Object System.Drawing.Point(330, 22)
    $script:numThreshold.Size = New-Object System.Drawing.Size(60, 25)
    $script:numThreshold.Minimum = 1
    $script:numThreshold.Maximum = 300
    $script:numThreshold.Value = 5
    $script:numThreshold.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $cardCtrl.Controls.Add($script:numThreshold)
    $script:btnSync = New-Object System.Windows.Forms.Button
    $script:btnSync.Text = "立即同步"
    $script:btnSync.Location = New-Object System.Drawing.Point(15, 55)
    $script:btnSync.Size = New-Object System.Drawing.Size(140, 30)
    $script:btnSync.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9, [System.Drawing.FontStyle]::Bold)
    $script:btnSync.BackColor = [System.Drawing.Color]::FromArgb(41, 98, 255)
    $script:btnSync.ForeColor = [System.Drawing.Color]::White
    $script:btnSync.FlatStyle = "Flat"
    $script:btnSync.Cursor = "Hand"
    $script:btnSync.Add_Click({ Invoke-TimeSync -AutoSync $false })
    $cardCtrl.Controls.Add($script:btnSync)
    $script:chkAutoSync = New-Object System.Windows.Forms.CheckBox
    $script:chkAutoSync.Text = "自动同步 (每5分钟)"
    $script:chkAutoSync.Location = New-Object System.Drawing.Point(175, 58)
    $script:chkAutoSync.Size = New-Object System.Drawing.Size(160, 24)
    $script:chkAutoSync.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $script:chkAutoSync.Add_CheckedChanged({
        if ($script:chkAutoSync.Checked) {
            $script:autoSyncTimer = New-Object System.Windows.Forms.Timer
            $script:autoSyncTimer.Interval = 300000
            $script:autoSyncTimer.Add_Tick({ Invoke-TimeSync -AutoSync $true })
            $script:autoSyncTimer.Start()
            Write-Log "自动同步已启用 (每5分钟)" "Info"
        } else {
            if ($script:autoSyncTimer) { $script:autoSyncTimer.Stop(); $script:autoSyncTimer.Dispose(); $script:autoSyncTimer = $null }
            Write-Log "自动同步已关闭" "Info"
        }
    })
    $cardCtrl.Controls.Add($script:chkAutoSync)
    $btnRefresh = New-Object System.Windows.Forms.Button
    $btnRefresh.Text = "仅检测"
    $btnRefresh.Location = New-Object System.Drawing.Point(345, 55)
    $btnRefresh.Size = New-Object System.Drawing.Size(110, 30)
    $btnRefresh.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $btnRefresh.FlatStyle = "Flat"
    $btnRefresh.Cursor = "Hand"
    $btnRefresh.Add_Click({ Invoke-CheckOnly })
    $cardCtrl.Controls.Add($btnRefresh)
    $mainPanel.Controls.Add($cardCtrl)

    $y += 105

    $cardLog = New-Object System.Windows.Forms.GroupBox
    $cardLog.Text = "操作日志"
    $cardLog.Size = New-Object System.Drawing.Size(474, 160)
    $cardLog.Location = New-Object System.Drawing.Point(0, $y)
    $cardLog.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 9)
    $script:txtLog = New-Object System.Windows.Forms.TextBox
    $script:txtLog.Location = New-Object System.Drawing.Point(10, 22)
    $script:txtLog.Size = New-Object System.Drawing.Size(454, 128)
    $script:txtLog.Multiline = $true
    $script:txtLog.ScrollBars = "Vertical"
    $script:txtLog.ReadOnly = $true
    $script:txtLog.Font = New-Object System.Drawing.Font("Consolas", 8.5)
    $script:txtLog.BackColor = [System.Drawing.Color]::FromArgb(30, 30, 30)
    $script:txtLog.ForeColor = [System.Drawing.Color]::FromArgb(200, 200, 200)
    $cardLog.Controls.Add($script:txtLog)
    $mainPanel.Controls.Add($cardLog)

    $form.Controls.Add($mainPanel)

    $adminLabel = New-Object System.Windows.Forms.Label
    $adminLabel.Size = New-Object System.Drawing.Size(520, 20)
    $adminLabel.Location = New-Object System.Drawing.Point(0, 538)
    $adminLabel.TextAlign = "MiddleCenter"
    $adminLabel.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 8)
    if (Test-AdminPrivilege) {
        $adminLabel.Text = "已以管理员身份运行"
        $adminLabel.ForeColor = [System.Drawing.Color]::FromArgb(46, 139, 87)
    } else {
        $adminLabel.Text = "未以管理员身份运行 - 修改系统时间需要管理员权限"
        $adminLabel.ForeColor = [System.Drawing.Color]::FromArgb(220, 20, 60)
    }
    $form.Controls.Add($adminLabel)

    $clockTimer = New-Object System.Windows.Forms.Timer
    $clockTimer.Interval = 1000
    $clockTimer.Add_Tick({
        if ($script:lblSystemTime -and $script:lblSystemTime.Text -ne "--") {
            $script:lblSystemTime.Text = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss.fff")
        }
    })
    $clockTimer.Start()

    Write-Log "系统时间同步工具已启动"
    Write-Log "当前系统时间: $((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))"
    if (Test-AdminPrivilege) { Write-Log "管理员权限: 已获取" "Success" } else { Write-Log "管理员权限: 未获取 (修改时间需管理员权限)" "Warning" }
    Write-Log "请点击 [立即同步] 或 [仅检测] 开始操作"

    $form.Add_Shown({
        $form.Activate()
        # 启动后自动检测一次时间偏差（只检测，不修改时间），
        # 用户打开即可看到本机时间是否准确
        $startupTimer = New-Object System.Windows.Forms.Timer
        $startupTimer.Interval = 1200
        $startupTimer.Add_Tick({
            $startupTimer.Stop(); $startupTimer.Dispose()
            Write-Log "启动时自动检测..."
            Invoke-CheckOnly
        })
        $startupTimer.Start()
    })

    Write-Host "窗口已打开，请查看桌面。"
    [void]$form.ShowDialog()

    if ($script:autoSyncTimer) { $script:autoSyncTimer.Stop(); $script:autoSyncTimer.Dispose() }
    $clockTimer.Stop(); $clockTimer.Dispose()
}
catch {
    Write-Host "发生错误: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor Gray
    $errorForm = New-Object System.Windows.Forms.Form
    $errorForm.Text = "错误"
    $errorForm.Size = New-Object System.Drawing.Size(500, 300)
    $errorForm.StartPosition = "CenterScreen"
    $errorTextBox = New-Object System.Windows.Forms.TextBox
    $errorTextBox.Multiline = $true
    $errorTextBox.ScrollBars = "Vertical"
    $errorTextBox.ReadOnly = $true
    $errorTextBox.Dock = "Fill"
    $errorTextBox.Font = New-Object System.Drawing.Font("Consolas", 9)
    $errorTextBox.Text = "错误详情:`r`n$($_.Exception.Message)`r`n`r`n堆栈:`r`n$($_.ScriptStackTrace)"
    $errorForm.Controls.Add($errorTextBox)
    [void]$errorForm.ShowDialog()
}
