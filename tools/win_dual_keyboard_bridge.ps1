<#
Gunarok Windows Dual-Keyboard Bridge v2 (Tournament-Grade, Zero-Install, Zero-Driver!)
Improvements over v1:
  - NKRO / Multi-Endpoint Gaming Keyboard Support (auto-groups secondary USB HID interfaces by VID/PID!)
  - Zero-allocation Raw Input hot path + High Process Priority (no GC pauses or message stalls during mashing!)
  - Hardware ScanCode (MakeCode) + VKey dual decoding + OS auto-repeat filtering
  - 16-byte "GK2V" v2 UDP protocol with rising-edge tap latching + 60Hz state refresh + monotonic seq counter
  - Full Revamp v6.8 controls for BOTH P1 & P2:
      WASD = Move / Block (Hold Back) / Parry (Tap Back)
      U = Light | I = Heavy | O = Seize | P = Ultimate
      J = Skill Macro (U+I) | SPACE = Burst Macro (U+I+O) | Q/E = 3v3 Tag Switch

Compatible with Windows PowerShell 5.1 (built into every Windows 10/11 PC) and PowerShell 7+.
#>

$ErrorActionPreference = "Stop"

$csharpCode = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Windows.Forms;

public class GunarokDualKeyboardBridgeV2 : NativeWindow
{
    private const int WM_INPUT = 0x00FF;
    private const uint RID_INPUT = 0x10000003;
    private const uint RIM_TYPEKEYBOARD = 1;
    private const uint RIDEV_INPUTSINK = 0x00000100;
    private const uint RIDI_DEVICENAME = 0x20000007;
    private const ushort RI_KEY_BREAK = 0x0001;
    private const ushort RI_KEY_E0 = 0x0002;

    // Hardware AT Set-1 ScanCodes (layout-independent, immune to Shift/Alt/CapsLock)
    private const ushort SC_Q = 0x10;
    private const ushort SC_W = 0x11;
    private const ushort SC_E = 0x12;
    private const ushort SC_U = 0x16;
    private const ushort SC_I = 0x17;
    private const ushort SC_O = 0x18;
    private const ushort SC_P = 0x19;
    private const ushort SC_A = 0x1E;
    private const ushort SC_S = 0x1F;
    private const ushort SC_D = 0x20;
    private const ushort SC_J = 0x24;
    private const ushort SC_SPACE = 0x39;
    private const ushort SC_F9 = 0x43;

    // Virtual-Key fallbacks (for Bluetooth/virtual HID devices that omit MakeCode)
    private const ushort VK_SPACE = 0x20;
    private const ushort VK_A = 0x41;
    private const ushort VK_D = 0x44;
    private const ushort VK_E = 0x45;
    private const ushort VK_I = 0x49;
    private const ushort VK_J = 0x4A;
    private const ushort VK_O = 0x4F;
    private const ushort VK_P = 0x50;
    private const ushort VK_Q = 0x51;
    private const ushort VK_S = 0x53;
    private const ushort VK_U = 0x55;
    private const ushort VK_W = 0x57;
    private const ushort VK_F9 = 0x78;

    // Bitmask positions (MUST match scripts/autoload/game_state.gd DUAL_KB_BITS!)
    private const ushort BIT_LEFT        = 1 << 0;  // A
    private const ushort BIT_RIGHT       = 1 << 1;  // D
    private const ushort BIT_JUMP        = 1 << 2;  // W
    private const ushort BIT_CROUCH      = 1 << 3;  // S
    private const ushort BIT_LIGHT       = 1 << 4;  // U
    private const ushort BIT_HEAVY       = 1 << 5;  // I
    private const ushort BIT_SEIZE       = 1 << 6;  // O
    private const ushort BIT_BLOCK       = 1 << 7;  // (reserved)
    private const ushort BIT_ULTIMATE    = 1 << 8;  // P
    private const ushort BIT_TAG         = 1 << 9;  // Q or E
    private const ushort BIT_SKILL_MACRO = 1 << 10; // J (U+I macro)
    private const ushort BIT_BURST_MACRO = 1 << 11; // SPACE (U+I+O macro)

    [StructLayout(LayoutKind.Sequential)]
    private struct RAWINPUTDEVICE
    {
        public ushort usUsagePage;
        public ushort usUsage;
        public uint dwFlags;
        public IntPtr hwndTarget;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RAWINPUTHEADER
    {
        public uint dwType;
        public uint dwSize;
        public IntPtr hDevice;
        public IntPtr wParam;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RAWKEYBOARD
    {
        public ushort MakeCode;
        public ushort Flags;
        public ushort Reserved;
        public ushort VKey;
        public uint Message;
        public uint ExtraInformation;
    }

    [StructLayout(LayoutKind.Sequential)]
    private struct RAWINPUT
    {
        public RAWINPUTHEADER header;
        public RAWKEYBOARD keyboard;
    }

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool RegisterRawInputDevices(
        RAWINPUTDEVICE[] pRawInputDevices,
        uint uiNumDevices,
        uint cbSize
    );

    [DllImport("user32.dll", SetLastError = true)]
    private static extern uint GetRawInputData(
        IntPtr hRawInput,
        uint uiCommand,
        IntPtr pData,
        ref uint pcbSize,
        uint cbSizeHeader
    );

    [DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern uint GetRawInputDeviceInfo(
        IntPtr hDevice,
        uint uiCommand,
        IntPtr pData,
        ref uint pcbSize
    );

    private readonly uint _headerSize;
    private IntPtr _rawBuf;
    private int _rawBufSize;

    // NKRO multi-endpoint support: each player can own multiple HID hDevice handles from the same physical keyboard!
    private readonly HashSet<IntPtr> _p1Devices = new HashSet<IntPtr>();
    private readonly HashSet<IntPtr> _p2Devices = new HashSet<IntPtr>();
    private readonly Dictionary<IntPtr, string> _deviceNames = new Dictionary<IntPtr, string>();
    private string _p1VidPid = "";
    private string _p2VidPid = "";
    private IntPtr _p1Primary = IntPtr.Zero;
    private IntPtr _p2Primary = IntPtr.Zero;

    private int _pairStage = 0; // 0 = waiting P1, 1 = waiting P2, 2 = active
    private ushort _p1Mask = 0;
    private ushort _p2Mask = 0;
    private bool _p1Q = false, _p1E = false;
    private bool _p2Q = false, _p2E = false;
    private ushort _seq = 0;

    private readonly UdpClient _udp;
    private readonly IPEndPoint _endpoint;
    private readonly Timer _heartbeat;
    private readonly byte[] _packet = new byte[16];
    private static readonly Regex _vidPidRx = new Regex(@"VID_[0-9A-Fa-f]{4}&PID_[0-9A-Fa-f]{4}", RegexOptions.Compiled);

    public GunarokDualKeyboardBridgeV2(int port)
    {
        try
        {
            Process.GetCurrentProcess().PriorityClass = ProcessPriorityClass.High;
        }
        catch
        {
            // Normal priority fallback if OS restricts priority elevation
        }

        _headerSize = (uint)Marshal.SizeOf(typeof(RAWINPUTHEADER));
        _rawBufSize = 256;
        _rawBuf = Marshal.AllocHGlobal(_rawBufSize);

        _udp = new UdpClient();
        _udp.Client.SendBufferSize = 65536;
        _endpoint = new IPEndPoint(IPAddress.Loopback, port);
        // v2 Magic Header "GK2V"
        _packet[0] = (byte)'G';
        _packet[1] = (byte)'K';
        _packet[2] = (byte)'2';
        _packet[3] = (byte)'V';

        CreateParams cp = new CreateParams();
        cp.Caption = "GunarokDualKeyboardHiddenSinkV2";
        CreateHandle(cp);

        RAWINPUTDEVICE[] rid = new RAWINPUTDEVICE[1];
        rid[0].usUsagePage = 0x01; // Generic Desktop Controls
        rid[0].usUsage = 0x06;     // Keyboard
        rid[0].dwFlags = RIDEV_INPUTSINK;
        rid[0].hwndTarget = Handle;

        if (!RegisterRawInputDevices(rid, 1, (uint)Marshal.SizeOf(typeof(RAWINPUTDEVICE))))
        {
            throw new Exception("RegisterRawInputDevices failed with Win32 error: " + Marshal.GetLastWin32Error());
        }

        // 60 Hz continuous state sync so held keys never go stale or stick
        _heartbeat = new Timer();
        _heartbeat.Interval = 16;
        _heartbeat.Tick += delegate(object sender, EventArgs e)
        {
            if (_pairStage == 2)
            {
                SendState(0, 0);
            }
        };
        _heartbeat.Start();

        PrintPrompt();
    }

    private void PrintPrompt()
    {
        Console.WriteLine("=====================================================================");
        Console.WriteLine("  GUNAROK  -  WINDOWS DUAL-KEYBOARD BRIDGE v2 (ZERO-DROP NKRO)");
        Console.WriteLine("  Zero drivers required! Keep this window open while playing.");
        Console.WriteLine("=====================================================================");
        Console.WriteLine("");
        Console.ForegroundColor = ConsoleColor.Cyan;
        Console.WriteLine("[1/2] Press ANY key on PLAYER 1's keyboard (built-in or external)...");
        Console.ResetColor();
    }

    private string GetRawDeviceName(IntPtr hDevice)
    {
        string cached;
        if (_deviceNames.TryGetValue(hDevice, out cached))
        {
            return cached;
        }
        uint size = 0;
        GetRawInputDeviceInfo(hDevice, RIDI_DEVICENAME, IntPtr.Zero, ref size);
        string result = "HID#" + hDevice.ToInt64().ToString("X");
        if (size > 0)
        {
            IntPtr buf = Marshal.AllocHGlobal((int)(size * 2));
            try
            {
                if (GetRawInputDeviceInfo(hDevice, RIDI_DEVICENAME, buf, ref size) > 0)
                {
                    string raw = Marshal.PtrToStringUni(buf);
                    if (!string.IsNullOrEmpty(raw))
                    {
                        result = raw;
                    }
                }
            }
            finally
            {
                Marshal.FreeHGlobal(buf);
            }
        }
        _deviceNames[hDevice] = result;
        return result;
    }

    private static string ShortName(string raw)
    {
        if (string.IsNullOrEmpty(raw)) return "Unknown";
        return raw.Length > 54 ? raw.Substring(0, 54) + "..." : raw;
    }

    private static string ExtractVidPid(string raw)
    {
        if (string.IsNullOrEmpty(raw)) return "";
        Match m = _vidPidRx.Match(raw);
        if (m.Success) return m.Value.ToUpperInvariant();
        // Laptop built-in PS/2 / I2C keyboard identifier (e.g., ACPI\PNP0303)
        int idx = raw.IndexOf("ACPI#", StringComparison.OrdinalIgnoreCase);
        if (idx >= 0)
        {
            int end = raw.IndexOf('#', idx + 5);
            return (end > idx) ? raw.Substring(idx, end - idx).ToUpperInvariant() : "ACPI_KB";
        }
        return "";
    }

    private int ResolvePlayerForDevice(IntPtr dev)
    {
        if (_p1Devices.Contains(dev)) return 1;
        if (_p2Devices.Contains(dev)) return 2;

        // NKRO gaming keyboards expose a 2nd HID endpoint when 4+ keys are pressed simultaneously!
        // Auto-bind secondary endpoint to the matching player whenever VID/PID uniquely identifies them.
        string vp = ExtractVidPid(GetRawDeviceName(dev));
        if (!string.IsNullOrEmpty(vp) && _p1VidPid != _p2VidPid)
        {
            if (vp == _p1VidPid)
            {
                _p1Devices.Add(dev);
                Console.ForegroundColor = ConsoleColor.DarkCyan;
                Console.WriteLine("  [NKRO] Linked secondary keyboard endpoint -> Player 1 (" + vp + ")");
                Console.ResetColor();
                return 1;
            }
            if (vp == _p2VidPid)
            {
                _p2Devices.Add(dev);
                Console.ForegroundColor = ConsoleColor.DarkMagenta;
                Console.WriteLine("  [NKRO] Linked secondary keyboard endpoint -> Player 2 (" + vp + ")");
                Console.ResetColor();
                return 2;
            }
        }
        return 0;
    }

    private void ResetPairing()
    {
        _p1Devices.Clear();
        _p2Devices.Clear();
        _p1Primary = IntPtr.Zero;
        _p2Primary = IntPtr.Zero;
        _p1VidPid = "";
        _p2VidPid = "";
        _p1Mask = 0;
        _p2Mask = 0;
        _p1Q = false; _p1E = false;
        _p2Q = false; _p2E = false;
        _pairStage = 0;
        SendState(0, 0);
        Console.WriteLine("");
        Console.ForegroundColor = ConsoleColor.Yellow;
        Console.WriteLine("Re-pairing keyboards...");
        Console.ResetColor();
        Console.ForegroundColor = ConsoleColor.Cyan;
        Console.WriteLine("[1/2] Press ANY key on PLAYER 1's keyboard...");
        Console.ResetColor();
    }

    protected override void WndProc(ref Message m)
    {
        if (m.Msg == WM_INPUT)
        {
            HandleRawInput(m.LParam);
        }
        base.WndProc(ref m);
    }

    private void HandleRawInput(IntPtr hRawInput)
    {
        uint dwSize = 0;
        GetRawInputData(hRawInput, RID_INPUT, IntPtr.Zero, ref dwSize, _headerSize);
        if (dwSize == 0)
        {
            return;
        }
        if ((int)dwSize > _rawBufSize)
        {
            Marshal.FreeHGlobal(_rawBuf);
            _rawBufSize = (int)dwSize + 64;
            _rawBuf = Marshal.AllocHGlobal(_rawBufSize);
        }
        if (GetRawInputData(hRawInput, RID_INPUT, _rawBuf, ref dwSize, _headerSize) != dwSize)
        {
            return;
        }

        RAWINPUT raw = (RAWINPUT)Marshal.PtrToStructure(_rawBuf, typeof(RAWINPUT));
        if (raw.header.dwType != RIM_TYPEKEYBOARD)
        {
            return;
        }

        IntPtr dev = raw.header.hDevice;
        if (dev == IntPtr.Zero)
        {
            return; // Ignore synthetic OS events
        }

        ushort vkey = raw.keyboard.VKey;
        ushort make = raw.keyboard.MakeCode;
        ushort flags = raw.keyboard.Flags;
        if (vkey == 0xFF && make == 0)
        {
            return; // Ignore Windows virtual prefix packet
        }

        bool isUp = (flags & RI_KEY_BREAK) != 0;
        bool isE0 = (flags & RI_KEY_E0) != 0;

        if (!isUp && (vkey == VK_F9 || (!isE0 && make == SC_F9)))
        {
            ResetPairing();
            return;
        }

        if (_pairStage == 0)
        {
            if (!isUp)
            {
                _p1Primary = dev;
                _p1Devices.Add(dev);
                string dn = GetRawDeviceName(dev);
                _p1VidPid = ExtractVidPid(dn);
                _pairStage = 1;
                Console.ForegroundColor = ConsoleColor.Green;
                Console.WriteLine("  OK! Player 1 locked -> " + ShortName(dn));
                Console.ResetColor();
                Console.ForegroundColor = ConsoleColor.Magenta;
                Console.WriteLine("[2/2] Now press ANY key on PLAYER 2's external keyboard...");
                Console.ResetColor();
            }
            return;
        }

        if (_pairStage == 1)
        {
            if (!isUp)
            {
                if (dev == _p1Primary)
                {
                    Console.ForegroundColor = ConsoleColor.Yellow;
                    Console.WriteLine("  (That was Player 1's keyboard - press a key on the OTHER keyboard!)");
                    Console.ResetColor();
                    return;
                }
                _p2Primary = dev;
                _p2Devices.Add(dev);
                string dn2 = GetRawDeviceName(dev);
                _p2VidPid = ExtractVidPid(dn2);
                _pairStage = 2;
                Console.ForegroundColor = ConsoleColor.Green;
                Console.WriteLine("  OK! Player 2 locked -> " + ShortName(dn2));
                Console.WriteLine("");
                Console.WriteLine("=====================================================================");
                Console.WriteLine("  DUAL KEYBOARD v2 ACTIVE! Launch or switch to GUNAROK now!");
                Console.WriteLine("  BOTH P1 & P2: WASD = Move (Hold Back=Block, Tap Back=Parry)");
                Console.WriteLine("                U = Light | I = Heavy | O = Seize | P = Ultimate");
                Console.WriteLine("                J = Skill Macro (U+I) | SPACE = Burst (U+I+O)");
                Console.WriteLine("                S,S = Simo Reload | Q/E = 3v3 Tag Switch");
                Console.WriteLine("  Press F9 anytime to re-pair. Close window to return to 1-KB mode.");
                Console.WriteLine("=====================================================================");
                Console.ResetColor();
                SendState(0, 0);
            }
            return;
        }

        int player = ResolvePlayerForDevice(dev);
        if (player == 0)
        {
            return;
        }

        ushort bit = DecodeKeyBit(make, vkey, isE0);
        if (bit == 0)
        {
            return;
        }

        bool isDown = !isUp;
        if (player == 1)
        {
            ushort prev = _p1Mask;
            UpdateMask(ref _p1Mask, ref _p1Q, ref _p1E, make, vkey, isE0, bit, isDown);
            if (_p1Mask != prev)
            {
                ushort p1Edge = (ushort)(_p1Mask & ~prev);
                SendState(p1Edge, 0);
            }
        }
        else
        {
            ushort prev = _p2Mask;
            UpdateMask(ref _p2Mask, ref _p2Q, ref _p2E, make, vkey, isE0, bit, isDown);
            if (_p2Mask != prev)
            {
                ushort p2Edge = (ushort)(_p2Mask & ~prev);
                SendState(0, p2Edge);
            }
        }
    }

    private static ushort DecodeKeyBit(ushort make, ushort vkey, bool isE0)
    {
        // Primary: physical AT Set-1 ScanCode (layout-independent, works even with modifiers held)
        if (!isE0 && make != 0)
        {
            switch (make)
            {
                case SC_A: return BIT_LEFT;
                case SC_D: return BIT_RIGHT;
                case SC_W: return BIT_JUMP;
                case SC_S: return BIT_CROUCH;
                case SC_U: return BIT_LIGHT;
                case SC_I: return BIT_HEAVY;
                case SC_O: return BIT_SEIZE;
                case SC_P: return BIT_ULTIMATE;
                case SC_Q: return BIT_TAG;
                case SC_E: return BIT_TAG;
                case SC_J: return BIT_SKILL_MACRO;
                case SC_SPACE: return BIT_BURST_MACRO;
            }
        }
        // Fallback: Virtual-Key code
        switch (vkey)
        {
            case VK_A: return BIT_LEFT;
            case VK_D: return BIT_RIGHT;
            case VK_W: return BIT_JUMP;
            case VK_S: return BIT_CROUCH;
            case VK_U: return BIT_LIGHT;
            case VK_I: return BIT_HEAVY;
            case VK_O: return BIT_SEIZE;
            case VK_P: return BIT_ULTIMATE;
            case VK_Q: return BIT_TAG;
            case VK_E: return BIT_TAG;
            case VK_J: return BIT_SKILL_MACRO;
            case VK_SPACE: return BIT_BURST_MACRO;
            default: return 0;
        }
    }

    private static void UpdateMask(
        ref ushort mask, ref bool qDown, ref bool eDown,
        ushort make, ushort vkey, bool isE0, ushort bit, bool pressed)
    {
        if (bit == BIT_TAG)
        {
            bool isQ = (!isE0 && make == SC_Q) || (make == 0 && vkey == VK_Q);
            if (isQ) qDown = pressed;
            else eDown = pressed;
            if (qDown || eDown) mask |= BIT_TAG;
            else mask &= unchecked((ushort)~BIT_TAG);
            return;
        }
        if (pressed) mask |= bit;
        else mask &= unchecked((ushort)~bit);
    }

    private void SendState(ushort p1Edge, ushort p2Edge)
    {
        ushort flags = (ushort)(_pairStage == 2 ? 1 : 0);
        _seq++;
        _packet[4]  = (byte)(_p1Mask & 0xFF);
        _packet[5]  = (byte)((_p1Mask >> 8) & 0xFF);
        _packet[6]  = (byte)(_p2Mask & 0xFF);
        _packet[7]  = (byte)((_p2Mask >> 8) & 0xFF);
        _packet[8]  = (byte)(flags & 0xFF);
        _packet[9]  = (byte)((flags >> 8) & 0xFF);
        _packet[10] = (byte)(p1Edge & 0xFF);
        _packet[11] = (byte)((p1Edge >> 8) & 0xFF);
        _packet[12] = (byte)(p2Edge & 0xFF);
        _packet[13] = (byte)((p2Edge >> 8) & 0xFF);
        _packet[14] = (byte)(_seq & 0xFF);
        _packet[15] = (byte)((_seq >> 8) & 0xFF);
        try
        {
            _udp.Send(_packet, _packet.Length, _endpoint);
        }
        catch
        {
            // Ignore transient loopback errors
        }
    }

    public static void Run(int port)
    {
        GunarokDualKeyboardBridgeV2 bridge = new GunarokDualKeyboardBridgeV2(port);
        Application.Run();
        GC.KeepAlive(bridge);
    }
}
'@

Add-Type -TypeDefinition $csharpCode -ReferencedAssemblies System.Windows.Forms, System.Drawing
[GunarokDualKeyboardBridgeV2]::Run(47291)
