# LG 모니터 자동 전환(윈도우용)을 설치합니다. 지울 때는 -Uninstall을 붙여 주세요.
param([string]$MacHost, [switch]$Uninstall)
$ErrorActionPreference = "Stop"
$dir = "$env:LOCALAPPDATA\LgSwitch"
$exe = "$dir\LgSwitch.exe"
$run = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"

Get-Process LgSwitch -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 1
if ($Uninstall) {
  Remove-ItemProperty $run -Name LgSwitch -ErrorAction SilentlyContinue
  Remove-Item $exe, "$dir\LgSwitch.cs" -ErrorAction SilentlyContinue
  Write-Host "삭제했습니다."
  return
}
if (-not $MacHost) { $MacHost = Read-Host "맥 주소를 입력해 주세요 (맥 설치 화면에 나온 주소)" }
if ($MacHost -notmatch '^[A-Za-z0-9.\-]+$') { throw "맥 주소가 올바르지 않습니다." }

New-Item -ItemType Directory $dir -Force | Out-Null
$source = @'
// Logi Flow를 따라 LG 모니터 입력을 바꿔 주는 윈도우용 프로그램입니다.
// 입력이 이 PC에 들어오기 시작하면 맥에 "TAKE"를 보내고,
// 맥이 "TAKE"를 보내오면 NVIDIA 드라이버로 모니터를 맥으로 넘깁니다.
// 윈도우가 종료되거나 재시작될 때는 꺼지기 전에 모니터와 마우스, 키보드를 모두 맥으로 넘깁니다.
// 입력이 있었는지만 확인하며, 키 내용이나 좌표는 읽거나 보내지 않습니다.
using System;
using System.Collections.Generic;
using System.IO;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Microsoft.Win32.SafeHandles;

static class LgSwitch
{
    const int Port = 47110;
    const byte ToMac = 0x90;        // HDMI 1로 전환하는 LG 전용 코드입니다
    static volatile byte macInput = ToMac;
    const int MacChannel = 1;       // 마우스와 키보드의 Easy-Switch에서 맥이 등록된 번호입니다
    const int DisplayIndex = 0;     // 모니터가 여러 대면 번호를 바꿔 주세요
    const int PollMs = 25, Hits = 4, WindowMs = 500, HoldoffMs = 1500;

    static readonly object Gate = new object();
    static TcpClient client;
    static bool mine;
    static long ignoreUntil;
    static string logPath;

    static long Now { get { return System.Diagnostics.Stopwatch.GetTimestamp() * 1000 / System.Diagnostics.Stopwatch.Frequency; } }

    static void Log(string s)
    {
        try { File.AppendAllText(logPath, DateTime.Now.ToString("MM-dd HH:mm:ss ") + s + Environment.NewLine, Encoding.UTF8); }
        catch (IOException) { }
    }

    static int Main(string[] args)
    {
        logPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "lgswitch.log");
        if (args.Length == 1 && args[0] == "--to-mac") { GiveAll(); return 0; }
        if (args.Length != 1) { Log("맥 주소가 필요합니다"); return 1; }
        bool first;
        using (var mutex = new Mutex(true, "LgSwitchSingle", out first))
        {
            if (!first) return 0;
            new Thread(Watch) { IsBackground = true }.Start();
            new Thread(ShutdownWindow.Run) { IsBackground = true }.Start();
            bool reported = false;
            while (true)
            {
                try { Session(args[0]); reported = false; }
                catch (Exception e)
                {
                    if (!reported) Log("맥에 연결하지 못해 계속 다시 시도합니다: " + e.Message);
                    reported = true;
                }
                Thread.Sleep(3000);
            }
        }
    }

    static void Session(string host)
    {
        using (var c = new TcpClient(AddressFamily.InterNetwork))
        {
            c.Connect(host, Port);
            c.NoDelay = true;
            var stream = c.GetStream();
            stream.ReadTimeout = 15000;
            lock (Gate) { client = c; mine = false; }
            Log("맥에 연결됐습니다");
            Send("PORT?");
            using (new Timer(delegate { Send("PING"); }, null, 0, 5000))
            {
                try
                {
                    var reader = new StreamReader(stream, Encoding.ASCII);
                    string line;
                    while ((line = reader.ReadLine()) != null)
                    {
                        if (line == "TAKE") Give();
                        if (line.StartsWith("PORT ", StringComparison.Ordinal))
                        {
                            byte port;
                            if (byte.TryParse(line.Substring(5), out port) &&
                                (port == 144 || port == 145 || port == 208 || port == 209 || port == 210))
                            {
                                macInput = port;
                                Log("맥 입력을 설정했습니다. " + port);
                            }
                        }
                    }
                }
                catch (IOException) { }
                finally
                {
                    lock (Gate) { client = null; mine = false; }
                    Log("맥 연결이 끊겼습니다");
                }
            }
        }
    }

    static bool Send(string s)
    {
        lock (Gate)
        {
            if (client == null) return false;
            try
            {
                var b = Encoding.ASCII.GetBytes(s + "\n");
                client.GetStream().Write(b, 0, b.Length);
                return true;
            }
            catch (Exception) { return false; }
        }
    }

    public static void GiveAll()
    {
        Give();
        Log("마우스와 키보드를 맥으로 넘깁니다: " + Logi.Switch(MacChannel));
    }

    static void Give()
    {
        lock (Gate) { mine = false; ignoreUntil = Now + HoldoffMs; }
        Log("모니터를 맥으로 넘깁니다: " + Nv.Switch(DisplayIndex, macInput));
    }

    static void Watch()
    {
        var hits = new Queue<long>();
        uint last = LastInput();
        while (true)
        {
            Thread.Sleep(PollMs);
            uint t = LastInput();
            bool moved = t != last;
            last = t;
            long now = Now;
            lock (Gate)
            {
                if (mine || client == null || now < ignoreUntil) { hits.Clear(); continue; }
                if (moved) hits.Enqueue(now);
                while (hits.Count > 0 && now - hits.Peek() >= WindowMs) hits.Dequeue();
                if (hits.Count < Hits) continue;
                hits.Clear();
                if (Send("TAKE")) { mine = true; Log("마우스가 윈도우로 왔습니다"); }
            }
        }
    }

    [StructLayout(LayoutKind.Sequential)]
    struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
    [DllImport("user32.dll")]
    static extern bool GetLastInputInfo(ref LASTINPUTINFO i);
    static uint LastInput()
    {
        var i = new LASTINPUTINFO();
        i.cbSize = 8;
        GetLastInputInfo(ref i);
        return i.dwTime;
    }
}

// 윈도우 종료 신호를 받는 보이지 않는 창입니다.
class ShutdownWindow : System.Windows.Forms.NativeWindow
{
    const int WM_ENDSESSION = 0x16;
    const long ENDSESSION_LOGOFF = 0x80000000;

    [DllImport("kernel32.dll")]
    static extern bool SetProcessShutdownParameters(uint level, uint flags);

    public static void Run()
    {
        // 다른 프로그램이 모두 닫힌 뒤 마지막에 신호를 받도록 합니다
        SetProcessShutdownParameters(0x100, 0);
        var window = new ShutdownWindow();
        window.CreateHandle(new System.Windows.Forms.CreateParams());
        System.Windows.Forms.Application.Run();
        GC.KeepAlive(window);
    }

    protected override void WndProc(ref System.Windows.Forms.Message m)
    {
        // 로그아웃은 제외하고, 종료나 재시작이 확정됐을 때만 넘깁니다
        if (m.Msg == WM_ENDSESSION && m.WParam != IntPtr.Zero && (m.LParam.ToInt64() & ENDSESSION_LOGOFF) == 0)
            LgSwitch.GiveAll();
        base.WndProc(ref m);
    }
}

// Logi Bolt 수신기에 연결된 장치의 Easy-Switch 채널을 바꿉니다.
static class Logi
{
    const int ReportSize = 20, WaitMs = 1500;
    const byte SoftwareId = 0x0B;

    [StructLayout(LayoutKind.Sequential)]
    struct InterfaceData { public int size; public Guid guid; public int flags; public IntPtr reserved; }

    [DllImport("hid.dll")]
    static extern void HidD_GetHidGuid(out Guid guid);
    [DllImport("hid.dll")]
    static extern bool HidD_GetPreparsedData(SafeFileHandle device, out IntPtr data);
    [DllImport("hid.dll")]
    static extern bool HidD_FreePreparsedData(IntPtr data);
    [DllImport("hid.dll")]
    static extern int HidP_GetCaps(IntPtr data, [Out] ushort[] caps);
    [DllImport("setupapi.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr SetupDiGetClassDevs(ref Guid guid, IntPtr enumerator, IntPtr parent, int flags);
    [DllImport("setupapi.dll")]
    static extern bool SetupDiEnumDeviceInterfaces(IntPtr set, IntPtr info, ref Guid guid, int index, ref InterfaceData data);
    [DllImport("setupapi.dll", CharSet = CharSet.Unicode)]
    static extern bool SetupDiGetDeviceInterfaceDetail(IntPtr set, ref InterfaceData data, IntPtr detail, int size, IntPtr needed, IntPtr info);
    [DllImport("setupapi.dll")]
    static extern bool SetupDiDestroyDeviceInfoList(IntPtr set);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
    static extern SafeFileHandle CreateFile(string path, uint access, uint share, IntPtr security, uint mode, uint flags, IntPtr template);

    static List<string> ReceiverPaths()
    {
        var paths = new List<string>();
        Guid guid;
        HidD_GetHidGuid(out guid);
        IntPtr set = SetupDiGetClassDevs(ref guid, IntPtr.Zero, IntPtr.Zero, 0x12);
        IntPtr detail = Marshal.AllocHGlobal(2048);
        try
        {
            var data = new InterfaceData();
            data.size = Marshal.SizeOf(typeof(InterfaceData));
            for (int i = 0; SetupDiEnumDeviceInterfaces(set, IntPtr.Zero, ref guid, i, ref data); i++)
            {
                Marshal.WriteInt32(detail, 8);
                if (!SetupDiGetDeviceInterfaceDetail(set, ref data, detail, 2048, IntPtr.Zero, IntPtr.Zero)) continue;
                string path = Marshal.PtrToStringUni(new IntPtr(detail.ToInt64() + 4));
                if (path.ToLowerInvariant().Contains("vid_046d&pid_c548")) paths.Add(path);
            }
        }
        finally { Marshal.FreeHGlobal(detail); SetupDiDestroyDeviceInfoList(set); }
        return paths;
    }

    // HID++ 긴 명령(20바이트)을 받는 통로인지 확인합니다
    static bool IsCommandPort(SafeFileHandle device)
    {
        IntPtr data;
        if (!HidD_GetPreparsedData(device, out data)) return false;
        var caps = new ushort[32];      // [1] 용도 페이지, [2] 입력 길이, [3] 출력 길이입니다
        HidP_GetCaps(data, caps);
        HidD_FreePreparsedData(data);
        return caps[1] == 0xFF00 && caps[2] == ReportSize && caps[3] == ReportSize;
    }

    static void Write(FileStream port, int slot, byte feature, int function, byte a, byte b)
    {
        var p = new byte[ReportSize];
        p[0] = 0x11;
        p[1] = (byte)slot;
        p[2] = feature;
        p[3] = (byte)(function << 4 | SoftwareId);
        p[4] = a;
        p[5] = b;
        port.Write(p, 0, p.Length);
    }

    static int SwitchDevices(FileStream port, int channel)
    {
        // 채널 전환 기능(0x1814)의 번호를 묻고, 답한 장치에만 전환 명령을 보냅니다
        for (int slot = 1; slot <= 6; slot++) Write(port, slot, 0, 0, 0x18, 0x14);
        int count = 0;
        var clock = System.Diagnostics.Stopwatch.StartNew();
        while (true)
        {
            var r = new byte[ReportSize];
            var pending = port.BeginRead(r, 0, r.Length, null, null);
            int left = WaitMs - (int)clock.ElapsedMilliseconds;
            if (left <= 0 || !pending.AsyncWaitHandle.WaitOne(left)) return count;
            port.EndRead(pending);
            if (r[0] != 0x11 || r[2] != 0 || r[3] != SoftwareId || r[4] == 0) continue;
            Write(port, r[1], r[4], 1, (byte)(channel - 1), 0);
            count++;
        }
    }

    public static string Switch(int channel)
    {
        try
        {
            bool found = false;
            int count = 0;
            foreach (string path in ReceiverPaths())
                using (var device = CreateFile(path, 0xC0000000, 3, IntPtr.Zero, 3, 0x40000000, IntPtr.Zero))
                {
                    if (device.IsInvalid || !IsCommandPort(device)) continue;
                    found = true;
                    using (var port = new FileStream(device, FileAccess.ReadWrite, 1, true))
                        count += SwitchDevices(port, channel);
                }
            return found ? count + "대에 명령을 보냈습니다" : "Logi Bolt 수신기를 찾지 못했습니다";
        }
        catch (Exception e) { return e.Message; }
    }
}

static class Nv
{
    [StructLayout(LayoutKind.Sequential)]
    public struct I2cInfo
    {
        public uint version, displayMask;
        public byte isDdcPort, devAddress;
        public IntPtr regAddress;
        public uint regSize;
        public IntPtr data;
        public uint size, speed, speedKhz;
        public byte portId;
        public uint isPortIdSet;
    }

    [DllImport("nvapi64.dll", EntryPoint = "nvapi_QueryInterface", CallingConvention = CallingConvention.Cdecl)]
    static extern IntPtr Query(uint id);

    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int InitFn();
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int EnumFn(int index, out IntPtr display);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int GpusFn(IntPtr display, [Out] IntPtr[] gpus, out uint count);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int OutputFn(IntPtr display, out uint output);
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int WriteFn(IntPtr gpu, ref I2cInfo info);

    static T Fn<T>(uint id) where T : class
    {
        IntPtr p = Query(id);
        if (p == IntPtr.Zero) throw new InvalidOperationException("NVAPI 함수를 찾지 못했습니다: 0x" + id.ToString("X8"));
        return (T)(object)Marshal.GetDelegateForFunctionPointer(p, typeof(T));
    }

    static void Check(int status, string what)
    {
        if (status != 0) throw new InvalidOperationException(what + " 실패 (" + status + ")");
    }

    public static string Switch(int index, byte value)
    {
        IntPtr reg = Marshal.AllocHGlobal(1), data = Marshal.AllocHGlobal(6);
        try
        {
            Check(Fn<InitFn>(0x0150E828)(), "NVAPI 초기화");
            IntPtr display;
            Check(Fn<EnumFn>(0x9ABDD40D)(index, out display), "모니터 찾기");
            var gpus = new IntPtr[64];
            uint count, output;
            Check(Fn<GpusFn>(0x34EF9506)(display, gpus, out count), "그래픽카드 찾기");
            Check(Fn<OutputFn>(0xD995937E)(display, out output), "출력 찾기");

            // DDC/CI 쓰기 패킷입니다: 6E 50 84 03 F4 00 <값> <체크섬>
            byte[] p = { 0x84, 0x03, 0xF4, 0x00, value, 0 };
            byte sum = 0x6E ^ 0x50;
            for (int i = 0; i < 5; i++) sum ^= p[i];
            p[5] = sum;
            Marshal.WriteByte(reg, 0x50);
            Marshal.Copy(p, 0, data, p.Length);

            var info = new I2cInfo();
            info.version = (uint)Marshal.SizeOf(typeof(I2cInfo)) | (3u << 16);
            info.displayMask = output;
            info.isDdcPort = 1;
            info.devAddress = 0x6E;
            info.regAddress = reg;
            info.regSize = 1;
            info.data = data;
            info.size = 6;
            info.speed = 27;
            Check(Fn<WriteFn>(0xE812EB07)(gpus[0], ref info), "모니터 명령");
            return "성공";
        }
        catch (Exception e) { return e.Message; }
        finally { Marshal.FreeHGlobal(reg); Marshal.FreeHGlobal(data); }
    }
}
'@
[IO.File]::WriteAllText("$dir\LgSwitch.cs", $source, (New-Object Text.UTF8Encoding $true))

# 윈도우에 기본으로 들어 있는 C# 컴파일러로 이 PC에서 직접 빌드합니다.
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /platform:x64 "/out:$exe" "$dir\LgSwitch.cs"
if ($LASTEXITCODE -ne 0) { throw "빌드에 실패했습니다." }

Set-ItemProperty $run -Name LgSwitch -Value "`"$exe`" $MacHost"
Start-Process $exe -ArgumentList $MacHost
Start-Sleep 5
Write-Host "설치했습니다. 최근 기록:"
Get-Content "$dir\lgswitch.log" -Encoding UTF8 -Tail 3 -ErrorAction SilentlyContinue
