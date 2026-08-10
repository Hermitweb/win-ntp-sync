===============================================
    TIME SYNC TOOL - 使用说明
    系统时间同步工具
===============================================

===============================================
一、功能简介
===============================================

本工具用于将 Windows 系统时间与标准时间源同步，
支持 4 种时间来源：百度、淘宝、京东、腾讯（HTTP Date 头），
并支持局域网 NTP 时间服务器模式。

===============================================
二、目录结构
===============================================

time-sync-tool/
├── 启动时间同步工具.bat   主入口：图形界面版（推荐）
├── 启动_控制台版.bat      入口：控制台版
├── TimeSync_Tool.bat      入口：菜单版（百度/NTP/检测）
├── TimeSync_Direct.bat    入口：内联命令版（免脚本文件）
├── Setup_LAN_Server.bat   入口：配置本机为 LAN 时间服务器
├── LAN_Client_Sync.bat    入口：局域网客户端同步
├── TimeSync.ps1           主程序：图形界面版
├── TimeSync.exe           GUI 打包版（ps2exe 产物）
├── TimeSync_CSharp.exe    C# 版编译产物（可直接运行）
├── README.txt             本说明
├── scripts/               辅助脚本
│   ├── TimeSync_Console.ps1   控制台单次检测版
│   ├── TimeSync_Menu.ps1      控制台菜单版
│   ├── Setup_LAN_Server.ps1   LAN 服务器配置实现
│   └── TestGUI.ps1            GUI 环境测试
├── src/                   C# 源码
│   ├── TimeSync.cs
│   └── TimeSync.csproj
├── web/
│   └── index.html         Web 页面版（浏览器打开）
└── tools/                 构建工具
    ├── BuildCSharp.bat    用 .NET Framework csc 编译 C# 版
    └── BuildEXE.ps1       用 ps2exe 将 ps1 打包为 exe

===============================================
三、各版本入口
===============================================

1. 图形界面版（推荐，功能最全）
   - 双击: 启动时间同步工具.bat
   - 功能: 多时间源选择、同步阈值、自动同步(每5分钟)、
           仅检测、实时时间显示、操作日志

2. C# 图形界面版
   - 双击: TimeSync_CSharp.exe
   - 功能: 多时间源、同步阈值、仅检测、毫秒级显示
   - 优点: 原生 .NET 程序，无需 PowerShell

3. 控制台版
   - 双击: 启动_控制台版.bat
   - 功能: 获取时间、显示偏差、超阈值自动同步

4. 菜单版
   - 双击: TimeSync_Tool.bat
   - 功能: 百度同步 / NTP 同步 / 仅检测

5. Web 页面版
   - 打开: web\index.html（浏览器）
   - 功能: 通过 timeapi.io 标准时间 API 显示时间偏差
   - 说明: 浏览器跨域限制下需访问公网 timeapi.io，
           纯内网请使用桌面版

===============================================
四、局域网时间服务器模式
===============================================

STEP 1: 在服务器电脑上
   - 双击: Setup_LAN_Server.bat（自动请求管理员权限）
   - 将本机配置为 NTP 时间服务器（开放 UDP 123 端口）
   - 记下计算机名

STEP 2: 在其他电脑上
   - 双击: LAN_Client_Sync.bat，输入服务器计算机名或 IP
   - 或命令行: w32tm /resync /computer:服务器计算机名

===============================================
五、构建方法
===============================================

C# 版（.NET Framework，无需 SDK）:
   tools\BuildCSharp.bat
   → 生成根目录 TimeSync_CSharp.exe

C# 版（.NET 8 SDK，可选）:
   cd src
   dotnet publish -c Release -r win-x64 --self-contained false

PowerShell 打包 exe（可选）:
   tools\BuildEXE.ps1（需管理员运行，自动安装 ps2exe）
   → 生成 TimeSync.exe / TimeSync_Console.exe

===============================================
六、常见问题
===============================================

Q: "Access Denied" / 修改时间失败？
A: 修改系统时间需要管理员权限，通过启动器运行
   （启动器会自动请求 UAC）。

Q: 网络超时 / 获取时间失败？
A: 检查网络连接，或切换其他时间来源
   （百度/淘宝/京东/腾讯）。

Q: 浏览器页面显示"获取时间失败"？
A: 需要能访问 https://timeapi.io；如被网络屏蔽，
   请改用桌面版工具。

Q: RPC server unavailable（局域网同步失败）？
A: - 服务器端确认已运行 Setup_LAN_Server.bat
   - 检查防火墙 UDP 123 端口
   - 确保在同一局域网

===============================================

NTP 参考服务器:
  time.windows.com
  ntp.ntsc.ac.cn
  pool.ntp.org

Windows 时间服务检查:
  sc query w32time
  net start w32time
  w32tm /query /source
  w32tm /resync /computer:SERVER_NAME

===============================================
