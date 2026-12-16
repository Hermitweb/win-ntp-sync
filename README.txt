===============================================
    TIME SYNC TOOL - 使用说明
    系统时间同步工具
===============================================

产品定位: 面向 Windows 办公/内网环境的绿色免安装
          时间同步工具箱。单机一键对时，局域网统一
          对时，无需安装，拷贝即用。

===============================================
一、快速上手
===============================================

1. 双击打开 <开始使用.html> 查看产品首页与功能引导
2. 双击 <启动时间同步工具.bat>（图形界面版，推荐）
   - 授权弹窗点「是」→ 打开后自动检测时间偏差
   - 偏差超过阈值时点「立即同步」即可修正
3. 局域网多台电脑时间不统一？
   - 一台电脑运行 Setup_LAN_Server.bat 设为时间服务器
   - 其他电脑运行 LAN_Client_Sync.bat 输入服务器名对时

===============================================
二、目录结构
===============================================

time-sync-tool/
├── 开始使用.html         产品首页/使用引导（先看这个）
├── 启动时间同步工具.bat   主入口：图形界面版（推荐）
├── 启动_控制台版.bat      入口：控制台版
├── TimeSync_Tool.bat      入口：菜单版（百度/NTP/检测）
├── TimeSync_Direct.bat    入口：内联命令版（免脚本文件）
├── Setup_LAN_Server.bat   入口：配置本机为 LAN 时间服务器
├── LAN_Client_Sync.bat    入口：局域网客户端同步
├── TimeSync.ps1           主程序：图形界面版
├── TimeSync.exe           ⚠️ 已过期：PowerShell GUI 旧版产物（缺启动自动检测），建议重新打包或改用 TimeSync.ps1
├── TimeSync_CSharp.exe    C# 版编译产物（可直接运行）
├── TimeSync.ico           应用图标（多尺寸）
├── app.png                产品 Logo 原图
├── README.txt             本说明
├── scripts/               辅助脚本
│   ├── TimeSync_Console.ps1   控制台单次检测版
│   ├── TimeSync_Menu.ps1      控制台菜单版
│   ├── TimeSync_Silent.ps1    静默同步（计划任务/批量用）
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
           仅检测、启动自动检测、实时时间显示、操作日志

2. C# 图形界面版
   - 双击: TimeSync_CSharp.exe
   - 功能: 多时间源、同步阈值、自动同步(每5分钟)、
           仅检测、启动即检测、毫秒级显示
   - 优点: 原生 .NET 程序，无需 PowerShell，带应用图标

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
五、无人值守自动对时（计划任务）
===============================================

用静默脚本配合 Windows 计划任务，每天自动对时一次：

  1. 以管理员身份打开命令提示符
  2. 注册计划任务（每天 9:00 运行）:

     schtasks /create /tn "TimeSync" /tr "powershell.exe -NoProfile -ExecutionPolicy Bypass -File D:\path\to\scripts\TimeSync_Silent.ps1" /sc daily /st 09:00 /ru SYSTEM /f

  3. 立即手动运行一次:

     schtasks /run /tn "TimeSync"

静默脚本参数:
  -Source baidu     时间来源（baidu/taobao/jd/qq）
  -Threshold 5      同步阈值秒数
  -Force            强制同步（忽略阈值）

退出码: 0=成功  1=获取时间/同步失败  2=需管理员权限

===============================================
六、构建方法
===============================================

C# 版（.NET Framework，无需 SDK）:
   tools\BuildCSharp.bat
   → 生成根目录 TimeSync_CSharp.exe（带应用图标）

C# 版（.NET 8 SDK，可选）:
   cd src
   dotnet publish -c Release -r win-x64 --self-contained false

PowerShell 打包 exe（可选）:
   tools\BuildEXE.ps1（需管理员运行，自动安装 ps2exe）
   → 生成 TimeSync.exe / TimeSync_Console.exe
   ⚠️ 每次修改 TimeSync.ps1 后必须重新打包，否则 exe 与脚本功能不一致

===============================================
七、安全说明
===============================================

1. 时间源已统一使用 HTTPS（百度/淘宝/京东/腾讯）。
   HTTP 明文传输下中间人可伪造 Date 响应头，而本工具
   会据此修改系统时间，属高危信任边界。

2. 合理性校验：服务器时间与本机偏差超过 1 天即视为
   时间源不可信，拒绝同步并告警。

3. 权限预检：同步前检查管理员权限，避免静默失败。
   （若企业网络存在 TLS 拦截，可改用 http://，但需承担
   时间被伪造的风险。）

===============================================
八、常见问题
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
