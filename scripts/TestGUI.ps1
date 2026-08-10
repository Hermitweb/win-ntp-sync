Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

try {
    $form = New-Object System.Windows.Forms.Form
    $form.Text = "测试窗口"
    $form.Size = New-Object System.Drawing.Size(400, 300)
    $form.StartPosition = "CenterScreen"

    $label = New-Object System.Windows.Forms.Label
    $label.Text = "如果看到这个窗口，说明 PowerShell GUI 正常"
    $label.AutoSize = $true
    $label.Location = New-Object System.Drawing.Point(30, 30)
    $label.Font = New-Object System.Drawing.Font("Microsoft YaHei UI", 10)
    $form.Controls.Add($label)

    $btnClose = New-Object System.Windows.Forms.Button
    $btnClose.Text = "关闭"
    $btnClose.Location = New-Object System.Drawing.Point(150, 200)
    $btnClose.Size = New-Object System.Drawing.Size(100, 30)
    $btnClose.Add_Click({ $form.Close() })
    $form.Controls.Add($btnClose)

    Write-Host "窗口即将显示..."
    [void]$form.ShowDialog()
    Write-Host "窗口已关闭"
}
catch {
    Write-Host "错误: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host $_.ScriptStackTrace -ForegroundColor Gray
    Read-Host "按回车退出"
}
