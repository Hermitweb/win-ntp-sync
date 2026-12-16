# 🕐 WinTimeSync / TimeSync 时间同步工具

<div align="center">

**面向 Windows 办公/内网环境的绿色免安装时间同步工具箱**

单机一键对时 · 局域网统一对时 · 无需安装，拷贝即用

[![Release](https://img.shields.io/github/v/release/Hermitweb/win-ntp-sync)](https://github.com/Hermitweb/win-ntp-sync/releases)
[![Platform](https://img.shields.io/badge/platform-Windows%207%2F8%2F10%2F11-brightgreen)]()
[![License](https://img.shields.io/github/license/Hermitweb/win-ntp-sync)](LICENSE)

</div>

## 🔒 安全说明

- **HTTPS 时间源**：桌面版 4 个时间源统一使用 HTTPS。HTTP 明文传输下中间人可伪造 `Date` 响应头，而本工具会据此修改系统时间，属高危信任边界。
- **可信性校验**：服务器时间与本机偏差超过 1 天即视为时间源不可信，**拒绝同步**并告警（防止脏缓存 / 时钟错误节点把系统时间拉到离谱值）。
- **权限预检**：同步前检查管理员权限，避免自动同步在后台每 5 分钟静默失败。

> 若企业网络存在 TLS 拦截导致全部时间源不可用，可手动将 `http://` 换回 `https://`，但需自行承担时间被伪造的风险。

## ✨ 功能特性

- **多时间源**：百度 / 淘宝 / 京东 / 腾讯 HTTPS 时间头，自动延迟补偿
- **图形界面**：时间偏差实时显示、同步阈值可调、自动同步（每 5 分钟）
- **启动即检测**：打开窗口自动检测本机时间偏差，无需手动操作（PowerShell GUI 与 C# 版均已实现）
- **局域网对时**：一键将本机设为 NTP 时间服务器，其他电脑批量对时
- **静默模式**：支持计划任务 / IT 批量部署，无人值守自动校准
- **多种形态**：PowerShell GUI / C# 原生 / 控制台 / 菜单 / Web 页面
- **绿色免安装**：无安装程序，无后台驻留，拷贝即用

## 🚀 快速开始

1. 双击 **`开始使用.html`** 查看产品首页与功能引导
2. 双击 **`启动时间同步工具.bat`**（图形界面版，推荐）
   - 授权弹窗点「是」→ 自动检测时间偏差 → 超阈值点「立即同步」
3. 局域网多台电脑时间不统一？
   - 一台电脑运行 `Setup_LAN_Server.bat` 设为时间服务器
   - 其他电脑运行 `LAN_Client_Sync.bat` 输入服务器名对时

## ⬇️ 下载

从 [Releases](https://github.com/Hermitweb/win-ntp-sync/releases) 下载：

| 文件 | 说明 |
|---|---|
| `TimeSync_CSharp.exe` | C# 原生图形界面版（免 PowerShell，推荐） |
| `TimeSync.exe` | ⚠️ 已过期的 PowerShell GUI 打包版（旧版脚本产物，缺少启动自动检测；请使用仓库内 `TimeSync.ps1` 或 `TimeSync_CSharp.exe`） |

> 也可直接克隆仓库本地运行，无需构建（脚本即用）。

## 🛠 构建

```bat
:: C# 版（.NET Framework 4.0+，无需 SDK）
tools\BuildCSharp.bat

:: PowerShell 打包 exe（需管理员 + 联网安装 ps2exe）
:: 注意：打包产物 TimeSync.exe 必须与 TimeSync.ps1 同步重建，否则功能落后
tools\BuildEXE.ps1
```

## 📁 目录结构

```
├── 开始使用.html         产品首页 / 使用引导
├── 启动时间同步工具.bat   图形界面版入口（推荐）
├── Setup_LAN_Server.bat  LAN 时间服务器设置
├── LAN_Client_Sync.bat   LAN 客户端同步
├── TimeSync.ps1          主程序（PowerShell GUI）
├── TimeSync_CSharp.exe   C# 原生版
├── scripts/              辅助脚本（含静默同步）
├── src/                  C# 源码
├── web/                  Web 页面版
└── tools/                构建工具
```

## 🤖 无人值守自动对时（计划任务）

```bat
schtasks /create /tn "TimeSync" /tr "powershell.exe -NoProfile -ExecutionPolicy Bypass -File D:\path\to\scripts\TimeSync_Silent.ps1" /sc daily /st 09:00 /ru SYSTEM /f
schtasks /run /tn "TimeSync"
```

## 📄 许可

[MIT](LICENSE)

详细说明见 [README.txt](README.txt)。
