using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Drawing;
using System.Globalization;
using System.Net;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Windows.Forms;

namespace TimeSyncTool
{
    public partial class MainForm : Form
    {
        // 时间来源列表
        // 统一使用 HTTPS：HTTP 明文传输下中间人可伪造 Date 响应头，
        // 而本工具会据此修改系统时间，属高危信任边界。
        // 实测 8 个端点均返回 Date 头且响应更快（部分 CDN 对 HTTPS 有直连优化）。
        // 若企业网络存在 TLS 拦截导致全部失败，可改为 http:// 使用，但需自行承担 spoofing 风险。
        private static readonly Dictionary<string, string> Sources = new Dictionary<string, string>
        {
            { "百度", "https://www.baidu.com" },
            { "淘宝", "https://www.taobao.com" },
            { "京东", "https://www.jd.com" },
            { "腾讯", "https://www.qq.com" }
        };

        // 合理性上限：服务器时间与本机偏差超过 1 天即视为时间源不可信。
        // 防止时间源返回异常 Date 头（脏缓存、时钟错误的节点）把本机时间拉到离谱值。
        private const double MaxSaneOffsetSeconds = 86400.0;

        private Label lblServerTime, lblSystemTime, lblDiff, lblStatus, lblSource, lblAdmin;
        private Button btnSync, btnCheck;
        private TextBox txtLog;
        private ComboBox cmbSource;
        private NumericUpDown numThreshold;
        private CheckBox chkAutoSync;
        private Timer autoTimer;
        private BackgroundWorker worker;

        public MainForm()
        {
            InitializeComponent();

            autoTimer = new Timer();
            autoTimer.Interval = 300000; // 每 5 分钟
            autoTimer.Tick += autoTimer_Tick;

            worker = new BackgroundWorker();
            worker.DoWork += worker_DoWork;
            worker.RunWorkerCompleted += worker_RunWorkerCompleted;

            // 启动时自动检测一次时间偏差（只检测，不修改时间），
            // 与 PowerShell GUI 版行为一致：打开窗口即可看到本机时间是否准确
            this.Shown += MainForm_Shown;
        }

        private void MainForm_Shown(object sender, EventArgs e)
        {
            StartSync(false);
        }

        private void btnSync_Click(object sender, EventArgs e)
        {
            StartSync(true);
        }

        private void btnCheck_Click(object sender, EventArgs e)
        {
            StartSync(false);
        }

        private void chkAutoSync_CheckedChanged(object sender, EventArgs e)
        {
            if (chkAutoSync.Checked)
            {
                autoTimer.Start();
                AppendLog("自动同步已启用 (每5分钟)", "Info");
            }
            else
            {
                autoTimer.Stop();
                AppendLog("自动同步已关闭", "Info");
            }
        }

        private void autoTimer_Tick(object sender, EventArgs e)
        {
            StartSync(true);
        }

        private void StartSync(bool doSync)
        {
            if (worker.IsBusy) { return; }

            string sourceName = cmbSource.SelectedItem != null ? cmbSource.SelectedItem.ToString() : "百度";
            string url = Sources.ContainsKey(sourceName) ? Sources[sourceName] : Sources["百度"];
            int threshold = (int)numThreshold.Value;

            SetBusy(true, doSync);
            worker.RunWorkerAsync(new object[] { url, sourceName, doSync, threshold });
        }

        private void worker_DoWork(object sender, DoWorkEventArgs e)
        {
            object[] args = (object[])e.Argument;
            string url = (string)args[0];
            string sourceName = (string)args[1];
            bool doSync = (bool)args[2];
            int threshold = (int)args[3];

            HttpWebRequest request = (HttpWebRequest)WebRequest.Create(url);
            request.Timeout = 10000;
            request.Method = "HEAD";

            using (HttpWebResponse response = (HttpWebResponse)request.GetResponse())
            {
                string dateHeader = response.Headers["Date"];
                if (string.IsNullOrEmpty(dateHeader))
                {
                    throw new Exception("服务器未返回 Date 响应头");
                }

                // HTTP Date 头格式: "ddd, dd MMM yyyy HH:mm:ss GMT"，'GMT' 为字面量，
                // 显式标记为 UTC 再转本地时间，避免依赖解析器的隐式时区行为
            DateTime serverTime = DateTime.SpecifyKind(
                    DateTime.ParseExact(dateHeader, "ddd, dd MMM yyyy HH:mm:ss 'GMT'", CultureInfo.InvariantCulture),
                    DateTimeKind.Utc).ToLocalTime();
                DateTime systemTime = DateTime.Now;
                double diff = (systemTime - serverTime).TotalSeconds;
                double absDiff = Math.Abs(diff);
                bool sane = absDiff <= MaxSaneOffsetSeconds;

                e.Result = new object[] { serverTime, systemTime, absDiff, sourceName, doSync, threshold, sane };
            }
        }

        private void worker_RunWorkerCompleted(object sender, RunWorkerCompletedEventArgs e)
        {
            try
            {
                if (e.Error != null)
                {
                    AppendLog("错误: " + e.Error.Message, "Error");
                    return;
                }

                object[] result = (object[])e.Result;
                DateTime serverTime = (DateTime)result[0];
                DateTime systemTime = (DateTime)result[1];
                double absDiff = (double)result[2];
                string sourceName = (string)result[3];
                bool doSync = (bool)result[4];
                int threshold = (int)result[5];
                bool sane = (bool)result[6];

                lblServerTime.Text = serverTime.ToString("yyyy-MM-dd HH:mm:ss.fff");
                lblSystemTime.Text = systemTime.ToString("yyyy-MM-dd HH:mm:ss.fff");
                lblSource.Text = "时间来源: " + sourceName;
                lblDiff.Text = absDiff.ToString("F3") + " 秒";

                // 颜色分级按固定阈值 1s/5s 判定（与状态提示一致），不随可配置阈值变化
                if (absDiff <= 1)
                {
                    lblDiff.ForeColor = Color.FromArgb(46, 139, 87);
                    lblStatus.Text = "● 时间正常";
                    lblStatus.ForeColor = Color.FromArgb(46, 139, 87);
                }
                else if (absDiff <= 5)
                {
                    lblDiff.ForeColor = Color.FromArgb(255, 165, 0);
                    lblStatus.Text = "● 轻微偏差";
                    lblStatus.ForeColor = Color.FromArgb(255, 165, 0);
                }
                else
                {
                    lblDiff.ForeColor = Color.FromArgb(220, 20, 60);
                    lblStatus.Text = "● 偏差较大";
                    lblStatus.ForeColor = Color.FromArgb(220, 20, 60);
                }

                AppendLog("服务器时间: " + serverTime.ToString("yyyy-MM-dd HH:mm:ss.fff") + " (来源: " + sourceName + ")", "Info");
                AppendLog("系统时间:   " + systemTime.ToString("yyyy-MM-dd HH:mm:ss.fff"), "Info");
                AppendLog("时间偏差:   " + absDiff.ToString("F3") + " 秒", "Info");

                // 合理性校验：时间源返回的服务器时间偏差超过 1 天即不可信，拒绝同步
                if (!sane)
                {
                    AppendLog("警告: 服务器时间与本机偏差超过 1 天，时间源不可信，已拒绝同步！", "Error");
                    AppendLog("请尝试切换其他时间来源或检查网络环境", "Warning");
                    return;
                }

                if (absDiff > threshold)
                {
                    if (!doSync)
                    {
                        AppendLog("偏差超过阈值 " + threshold + " 秒，请点击 [立即同步] 修正", "Warning");
                    }
                    else
                    {
                        AppendLog("偏差超过阈值 " + threshold + " 秒，正在同步...", "Info");
                        // 权限预检：避免无权限时静默失败。SetLocalTime 需要 SeTimeZonePrivilege（通常要求本地管理员）
                        if (!IsAdministrator())
                        {
                            AppendLog("同步失败！当前进程无管理员权限（修改系统时间需要管理员权限）", "Error");
                            AppendLog("请以管理员身份重新运行本程序", "Warning");
                        }
                        else if (SetSystemTime(serverTime))
                        {
                            AppendLog("系统时间已同步！", "Success");
                        }
                        else
                        {
                            AppendLog("同步失败！SetLocalTime 返回失败，请检查 Time Changes 用户权限", "Error");
                        }
                    }
                }
                else
                {
                    AppendLog("时间偏差在阈值 (" + threshold + " 秒) 内，无需同步", "Info");
                }
            }
            finally
            {
                SetBusy(false, false);
            }
        }

        // 使用 SetLocalTime（期望本地时间），避免 SetSystemTime（UTC）造成的时区偏差
        [DllImport("kernel32.dll")]
        private static extern bool SetLocalTime(ref SYSTEMTIME lpSystemTime);

        [StructLayout(LayoutKind.Sequential)]
        private struct SYSTEMTIME
        {
            public ushort wYear;
            public ushort wMonth;
            public ushort wDayOfWeek;
            public ushort wDay;
            public ushort wHour;
            public ushort wMinute;
            public ushort wSecond;
            public ushort wMilliseconds;
        }

        private bool SetSystemTime(DateTime dt)
        {
            SYSTEMTIME st = new SYSTEMTIME();
            st.wYear = (ushort)dt.Year;
            st.wMonth = (ushort)dt.Month;
            st.wDay = (ushort)dt.Day;
            st.wHour = (ushort)dt.Hour;
            st.wMinute = (ushort)dt.Minute;
            st.wSecond = (ushort)dt.Second;
            st.wMilliseconds = (ushort)dt.Millisecond;
            return SetLocalTime(ref st);
        }

        // 当前进程是否拥有管理员令牌（用于修改系统时间前的权限预检）
        private bool IsAdministrator()
        {
            try
            {
                WindowsIdentity id = WindowsIdentity.GetCurrent();
                WindowsPrincipal principal = new WindowsPrincipal(id);
                return principal.IsInRole(WindowsBuiltInRole.Administrator);
            }
            catch
            {
                return false;
            }
        }

        private void SetBusy(bool busy, bool syncing)
        {
            btnSync.Enabled = !busy;
            btnCheck.Enabled = !busy;
            cmbSource.Enabled = !busy;
            numThreshold.Enabled = !busy;
            if (busy)
            {
                btnSync.Text = syncing ? "同步中..." : "检测中...";
            }
            else
            {
                btnSync.Text = "立即同步";
                btnCheck.Text = "仅检测";
            }
        }

        private void AppendLog(string message, string type)
        {
            string prefix = "[信息]";
            switch (type)
            {
                case "Success": prefix = "[成功]"; break;
                case "Warning": prefix = "[警告]"; break;
                case "Error": prefix = "[错误]"; break;
            }
            txtLog.AppendText("[" + DateTime.Now.ToString("HH:mm:ss") + "] " + prefix + " " + message + "\r\n");
        }

        private void InitializeComponent()
        {
            this.Text = "系统时间同步工具";
            this.ClientSize = new Size(480, 430);
            this.FormBorderStyle = FormBorderStyle.FixedSingle;
            this.MaximizeBox = false;
            this.StartPosition = FormStartPosition.CenterScreen;
            this.Font = new Font("Microsoft YaHei UI", 9);

            Label lblServer = new Label();
            lblServer.Text = "服务器时间:";
            lblServer.Location = new Point(20, 20);
            lblServer.AutoSize = true;

            lblServerTime = new Label();
            lblServerTime.Text = "--";
            lblServerTime.Location = new Point(110, 20);
            lblServerTime.AutoSize = true;
            lblServerTime.Font = new Font("Consolas", 10, FontStyle.Bold);
            lblServerTime.ForeColor = Color.FromArgb(41, 98, 255);

            Label lblSystem = new Label();
            lblSystem.Text = "系统时间:";
            lblSystem.Location = new Point(20, 50);
            lblSystem.AutoSize = true;

            lblSystemTime = new Label();
            lblSystemTime.Text = "--";
            lblSystemTime.Location = new Point(110, 50);
            lblSystemTime.AutoSize = true;
            lblSystemTime.Font = new Font("Consolas", 10, FontStyle.Bold);

            Label lblDiffTitle = new Label();
            lblDiffTitle.Text = "时间偏差:";
            lblDiffTitle.Location = new Point(20, 80);
            lblDiffTitle.AutoSize = true;

            lblDiff = new Label();
            lblDiff.Text = "--";
            lblDiff.Location = new Point(110, 80);
            lblDiff.AutoSize = true;
            lblDiff.Font = new Font("Consolas", 10, FontStyle.Bold);

            lblStatus = new Label();
            lblStatus.Text = "● 未检测";
            lblStatus.Location = new Point(280, 80);
            lblStatus.AutoSize = true;
            lblStatus.ForeColor = Color.Gray;

            lblSource = new Label();
            lblSource.Text = "时间来源: --";
            lblSource.Location = new Point(20, 110);
            lblSource.AutoSize = true;
            lblSource.ForeColor = Color.Gray;

            Label lblSourceSelect = new Label();
            lblSourceSelect.Text = "时间来源:";
            lblSourceSelect.Location = new Point(20, 145);
            lblSourceSelect.AutoSize = true;

            cmbSource = new ComboBox();
            cmbSource.DropDownStyle = ComboBoxStyle.DropDownList;
            cmbSource.Location = new Point(110, 142);
            cmbSource.Size = new Size(110, 25);
            foreach (string key in Sources.Keys) { cmbSource.Items.Add(key); }
            cmbSource.SelectedIndex = 0;

            Label lblThreshold = new Label();
            lblThreshold.Text = "同步阈值(秒):";
            lblThreshold.Location = new Point(240, 145);
            lblThreshold.AutoSize = true;

            numThreshold = new NumericUpDown();
            numThreshold.Location = new Point(350, 142);
            numThreshold.Size = new Size(60, 25);
            numThreshold.Minimum = 1;
            numThreshold.Maximum = 300;
            numThreshold.Value = 5;

            btnSync = new Button();
            btnSync.Text = "立即同步";
            btnSync.Location = new Point(20, 180);
            btnSync.Size = new Size(130, 32);
            btnSync.BackColor = Color.FromArgb(41, 98, 255);
            btnSync.ForeColor = Color.White;
            btnSync.FlatStyle = FlatStyle.Flat;
            btnSync.Click += btnSync_Click;

            btnCheck = new Button();
            btnCheck.Text = "仅检测";
            btnCheck.Location = new Point(170, 180);
            btnCheck.Size = new Size(110, 32);
            btnCheck.FlatStyle = FlatStyle.Flat;
            btnCheck.Click += btnCheck_Click;

            chkAutoSync = new CheckBox();
            chkAutoSync.Text = "自动同步 (每5分钟)";
            chkAutoSync.Location = new Point(295, 186);
            chkAutoSync.AutoSize = true;
            chkAutoSync.CheckedChanged += chkAutoSync_CheckedChanged;

            txtLog = new TextBox();
            txtLog.Location = new Point(20, 225);
            txtLog.Size = new Size(440, 155);
            txtLog.Multiline = true;
            txtLog.ScrollBars = ScrollBars.Vertical;
            txtLog.ReadOnly = true;
            txtLog.Font = new Font("Consolas", 9);
            txtLog.BackColor = Color.FromArgb(30, 30, 30);
            txtLog.ForeColor = Color.FromArgb(200, 200, 200);

            lblAdmin = new Label();
            lblAdmin.AutoSize = false;
            lblAdmin.Location = new Point(20, 385);
            lblAdmin.Size = new Size(440, 22);
            lblAdmin.TextAlign = ContentAlignment.MiddleCenter;
            lblAdmin.Font = new Font("Microsoft YaHei UI", 8);
            if (IsAdministrator())
            {
                lblAdmin.Text = "已以管理员身份运行";
                lblAdmin.ForeColor = Color.FromArgb(46, 139, 87);
            }
            else
            {
                lblAdmin.Text = "未以管理员身份运行 - 修改系统时间需要管理员权限";
                lblAdmin.ForeColor = Color.FromArgb(220, 20, 60);
            }

            this.Controls.Add(lblServer);
            this.Controls.Add(lblServerTime);
            this.Controls.Add(lblSystem);
            this.Controls.Add(lblSystemTime);
            this.Controls.Add(lblDiffTitle);
            this.Controls.Add(lblDiff);
            this.Controls.Add(lblStatus);
            this.Controls.Add(lblSource);
            this.Controls.Add(lblSourceSelect);
            this.Controls.Add(cmbSource);
            this.Controls.Add(lblThreshold);
            this.Controls.Add(numThreshold);
            this.Controls.Add(btnSync);
            this.Controls.Add(btnCheck);
            this.Controls.Add(chkAutoSync);
            this.Controls.Add(txtLog);
            this.Controls.Add(lblAdmin);

            AppendLog("系统时间同步工具已启动 (C# 版)", "Info");
            AppendLog("请选择时间来源，点击 [立即同步] 或 [仅检测]", "Info");
        }
    }

    static class Program
    {
        [STAThread]
        static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
