===============================================
    TIME SYNC TOOL - 使用说明
    系统时间同步工具
===============================================

COMPUTER NAME: BF-202504241054
PROJECT PATH: D:\workspace\time-sync-tool

===============================================
一、功能简介
===============================================

本工具用于将 Windows 系统时间与标准时间源同步，
支持 4 种时间来源：百度、淘宝、京东、腾讯（HTTP Date 头）。

===============================================
二、版本说明
===============================================

1. 图形界面版（推荐）
   - 入口: 启动时间同步工具.bat 或 双击 TimeSync.ps1
   - 功能: 多时间源选择、同步阈值设置、自动同步(每5分钟)、
           仅检测、实时时间显示、操作日志
   - 需要管理员权限才能修改系统时间

2. C# 图形界面版
   - 入口: TimeSync_CSharp.exe（已编译）或双击 TimeSync.csproj 调试
   - 功能: 多时间源选择、同步阈值、仅检测、毫秒级显示
   - 优点: 编译为原生 .NET 程序，无需 PowerShell 环境
   - 重新编译: 运行 BuildCSharp.bat（需 .NET Framework 4.0+）
     或使用 dotnet build（需 .NET 8 SDK）

3. 控制台版
   - 入口: 启动_控制台版.bat 或 TimeSync_Console.ps1
   - 功能: 从百度获取时间，显示偏差，超阈值自动同步

4. 菜单版
   - 入口: TimeSync_Tool.bat 或 Run_Tool.bat
   - 功能: 控制台菜单：百度同步 / NTP 同步 / 仅检测

5. Web 页面版
   - 入口: 双击 index.html（浏览器打开）
   - 功能: 通过 timeapi.io 标准时间 API 显示时间偏差
   - 说明: 浏览器跨域限制下无法读取普通网站响应头，
           已改用支持 CORS 的标准时间接口（自动延迟补偿）

===============================================
三、局域网时间服务器模式
===============================================

STEP 1: 在服务器电脑上
   - 运行: Setup_LAN_Server.bat（自动请求管理员权限）
   - 将本机配置为 NTP 时间服务器（开放 UDP 123 端口）
   - 记下计算机名: BF-202504241054

STEP 2: 在其他电脑上
   - 运行: LAN_Client_Sync.bat，输入服务器计算机名或 IP
   - 或命令行: w32tm /resync /computer:BF-202504241054

===============================================
四、项目文件清单
===============================================

  TimeSync.ps1            图形界面主程序（功能最全）
  TimeSync.cs              C# 图形界面源码
  TimeSync.csproj          .NET 8 工程文件
  TimeSync_CSharp.exe      C# 版编译产物（可直接运行）
  TimeSync_Console.ps1     控制台单次检测版
  TimeSync_Menu.ps1        控制台菜单版
  SimpleSync.ps1           极简控制台版
  Setup_LAN_Server.ps1     LAN 时间服务器配置（管理员）
  Setup_LAN_Server.bat     LAN 服务器启动器
  LAN_Client_Sync.bat      LAN 客户端同步
  index.html               Web 页面版
  TestGUI.ps1              GUI 环境测试脚本
  BuildCSharp.bat          用 .NET Framework csc 编译 C# 版
  BuildEXE.ps1             用 ps2exe 将 ps1 打包为 exe
  启动时间同步工具.bat      图形界面版启动器
  启动_控制台版.bat         控制台版启动器
  TimeSync_Tool.bat        菜单版启动器
  Run_Tool.bat             菜单版备用启动器
  TimeSync_Direct.bat      内联命令版（免脚本文件）

===============================================
五、构建方法
===============================================

C# 版（.NET Framework）:
  BuildCSharp.bat
  → 生成 TimeSync_CSharp.exe

C# 版（.NET 8 SDK，可选）:
  dotnet publish -c Release -r win-x64 --self-contained false

PowerShell 打包 exe（可选）:
  BuildEXE.ps1（需以管理员运行，自动安装 ps2exe）

===============================================
六、常见问题
===============================================

Q: "Access Denied" 错误？
A: 右键以管理员身份运行。

Q: 修改时间失败 / 提示无权限？
A: 修改系统时间需要管理员权限，请通过启动器
   （会自动请求 UAC）运行。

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
