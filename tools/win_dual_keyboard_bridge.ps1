<#
Gunarok Windows Dual-Keyboard Bridge (Zero-Install, Zero-Driver!)
Uses built-in Windows User32 Raw Input API (RegisterRawInputDevices + RIDEV_INPUTSINK)
to separate two physical keyboards by hardware handle (hDevice) so BOTH Player 1
(built-in or external) and Player 2 (external) can play simultaneously using:
  WASD = Move/Block (Hold Back = Block, Tap Back = Parry) | U = Light | I = Heavy | O = Seize | P = Ultimate | U+I+O = Burst | Q/E = 3v3 Tag

Streams 10-byte UDP packets ("GK2K" + p1Mask + p2Mask + flags) to 127.0.0.1:47291.
Compatible with Windows PowerShell 5.1 (built into every Windows 10/11 PC) and PowerShell 7+.
#>

$ErrorActionPreference = "Stop"

$csharpCode = @'
using System;
using System.Collections.Generic;
using System.Net;
using System.Net.Sockets;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public class GunarokDualKeyboardBridge : NativeWindow
{
    private const int WM_INPUT = 0x00FF;
    private const uint RID_INPUT = 0x10000003;
    private const uint RIM_TYPEKEYBOARD = 1;
    private const uint RIDEV_INPUTSINK = 0x00000100;
    private const ushort RI_KEY_BREAK = 0x0001;

    // Virtual key codes for WASD + U I O P 0 + Q E + F9 (re-pair)
    private const ushort VK_A = 0x41;
    private const ushort VK_D = 0x44;
    private const ushort VK_E = 0x45;
    private const ushort VK_U = 0x55;
    private const ushort VK_I = 0x49;
    private const ushort VK_O = 0x4F;
    private const ushort VK_P = 0x50;
    private const ushort VK_Q = 0x51;
    private const ushort VK_S = 0x53;
    private const ushort VK_0 = 0x30;
    private const ushort VK_NUMPAD0 = 0x60;
    private const ushort VK_W = 0x57;
    private const ushort VK_F9 = 0x78;

    // Bitmask positions (must match scripts/autoload/game_state.gd!)
    private const ushort BIT_LEFT     = 1 << 0; // A
    private const ushort BIT_RIGHT    = 1 << 1; // D
    private const ushort BIT_JUMP     = 1 << 2; // W
    private const ushort BIT_CROUCH   = 1 << 3; // S
    private const ushort BIT_LIGHT    = 1 << 4; // F
    private const ushort BIT_HEAVY    = 1 << 5; // G
    private const ushort BIT_SEIZE    = 1 << 6; // H
    private const ushort BIT_BLOCK    = 1 << 7; // J
    private const ushort BIT_ULTIMATE = 1 << 8; // T
    private const ushort BIT_TAG      = 1 << 9; // Q or E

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

    private const uint RIDI_DEVICENAME = 0x20000007;

    private IntPtr _p1Device = IntPtr.Zero;
    private IntPtr _p2Device = IntPtr.Zero;
    private int _pairStage = 0; // 0 = waiting P1, 1 = waiting P2, 2 = active
    private ushort _p1Mask = 0;
    private ushort _p2Mask = 0;
    private bool _p1Q = false, _p1E = false;
    private bool _p2Q = false, _p2E = false;
    private readonly UdpClient _udp;
    private readonly IPEndPoint _endpoint;
    private readonly Timer _heartbeat;
    private readonly byte[] _packet = new byte[10];

    public GunarokDualKeyboardBridge(int port)
    {
        _udp = new UdpClient();
        _endpoint = new IPEndPoint(IPAddress.Loopback, port);
        _packet[0] = (byte)'G';
        _packet[1] = (byte)'K';
        _packet[2] = (byte)'2';
        _packet[3] = (byte)'K';

        CreateParams cp = new CreateParams();
        cp.Caption = "GunarokDualKeyboardHiddenSink";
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

        _heartbeat = new Timer();
        _heartbeat.Interval = 200;
        _heartbeat.Tick += delegate(object sender, EventArgs e)
        {
            if (_pairStage == 2)
            {
                SendState();
            }
        };
        _heartbeat.Start();

        PrintPrompt();
    }

    private void PrintPrompt()
    {
        Console.WriteLine("================================================================");
        Console.WriteLine("  GUNAROK  -  WINDOWS DUAL-KEYBOARD BRIDGE (WASD + U I O P)");
        Console.WriteLine("  Zero drivers required! Keep this window open while playing.");
        Console.WriteLine("================================================================");
        Console.WriteLine("");
        Console.ForegroundColor = ConsoleColor.Cyan;
        Console.WriteLine("[1/2] Press ANY key on PLAYER 1's keyboard (built-in or external)...");
        Console.ResetColor();
    }

    private string DescribeDevice(IntPtr hDevice)
    {
        uint size = 0;
        GetRawInputDeviceInfo(hDevice, RIDI_DEVICENAME, IntPtr.Zero, ref size);
        if (size == 0)
        {
            return "HID#" + hDevice.ToInt64().ToString("X");
        }
        IntPtr buf = Marshal.AllocHGlobal((int)(size * 2));
        try
        {
            if (GetRawInputDeviceInfo(hDevice, RIDI_DEVICENAME, buf, ref size) > 0)
            {
                string raw = Marshal.PtrToStringUni(buf);
                if (!string.IsNullOrEmpty(raw))
                {
                    if (raw.Length > 52)
                    {
                        return raw.Substring(0, 52) + "...";
                    }
                    return raw;
                }
            }
        }
        finally
        {
            Marshal.FreeHGlobal(buf);
        }
        return "HID#" + hDevice.ToInt64().ToString("X");
    }

    private void ResetPairing()
    {
        _p1Device = IntPtr.Zero;
        _p2Device = IntPtr.Zero;
        _p1Mask = 0;
        _p2Mask = 0;
        _p1Q = false; _p1E = false;
        _p2Q = false; _p2E = false;
        _pairStage = 0;
        SendState();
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
        uint headerSize = (uint)Marshal.SizeOf(typeof(RAWINPUTHEADER));
        GetRawInputData(hRawInput, RID_INPUT, IntPtr.Zero, ref dwSize, headerSize);
        if (dwSize == 0)
        {
            return;
        }

        IntPtr buffer = Marshal.AllocHGlobal((int)dwSize);
        try
        {
            if (GetRawInputData(hRawInput, RID_INPUT, buffer, ref dwSize, headerSize) != dwSize)
            {
                return;
            }

            RAWINPUT raw = (RAWINPUT)Marshal.PtrToStructure(buffer, typeof(RAWINPUT));
            if (raw.header.dwType != RIM_TYPEKEYBOARD)
            {
                return;
            }

            IntPtr dev = raw.header.hDevice;
            if (dev == IntPtr.Zero)
            {
                return; // Ignore synthetic / injected events
            }

            ushort vkey = raw.keyboard.VKey;
            if (vkey == 0xFF)
            {
                return; // Ignore Windows virtual prefix packet
            }

            bool isUp = (raw.keyboard.Flags & RI_KEY_BREAK) != 0;

            if (!isUp && vkey == VK_F9)
            {
                ResetPairing();
                return;
            }

            if (_pairStage == 0)
            {
                if (!isUp)
                {
                    _p1Device = dev;
                    _pairStage = 1;
                    Console.ForegroundColor = ConsoleColor.Green;
                    Console.WriteLine("  OK! Player 1 locked -> " + DescribeDevice(dev));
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
                    if (dev == _p1Device)
                    {
                        Console.ForegroundColor = ConsoleColor.Yellow;
                        Console.WriteLine("  (That was Player 1's keyboard — press a key on the OTHER keyboard!)");
                        Console.ResetColor();
                        return;
                    }
                    _p2Device = dev;
                    _pairStage = 2;
                    Console.ForegroundColor = ConsoleColor.Green;
                    Console.WriteLine("  OK! Player 2 locked -> " + DescribeDevice(dev));
                    Console.WriteLine("");
                    Console.WriteLine("================================================================");
                    Console.WriteLine("  DUAL KEYBOARD ACTIVE! Launch or switch to GUNAROK now!");
                    Console.WriteLine("  BOTH P1 & P2: WASD = Move (Hold Back=Block, Tap Back=Parry)");
                    Console.WriteLine("                U = Light | I = Heavy | O = Seize | P = Ultimate");
                    Console.WriteLine("                U+I+O = Burst | S,S = Simo Reload | Q/E = Tag");
                    Console.WriteLine("  Press F9 anytime to swap/re-pair keyboards. Close window to stop.");
                    Console.WriteLine("================================================================");
                    Console.ResetColor();
                    SendState();
                }
                return;
            }

            if (dev == _p1Device)
            {
                ushort prev = _p1Mask;
                UpdateMask(ref _p1Mask, ref _p1Q, ref _p1E, vkey, !isUp);
                if (_p1Mask != prev)
                {
                    SendState();
                }
            }
            else if (dev == _p2Device)
            {
                ushort prev = _p2Mask;
                UpdateMask(ref _p2Mask, ref _p2Q, ref _p2E, vkey, !isUp);
                if (_p2Mask != prev)
                {
                    SendState();
                }
            }
        }
        finally
        {
            Marshal.FreeHGlobal(buffer);
        }
    }

    private static void UpdateMask(ref ushort mask, ref bool qDown, ref bool eDown, ushort vkey, bool pressed)
    {
        ushort bit = 0;
        switch (vkey)
        {
            case VK_A: bit = BIT_LEFT; break;
            case VK_D: bit = BIT_RIGHT; break;
            case VK_W: bit = BIT_JUMP; break;
            case VK_S: bit = BIT_CROUCH; break;
            case VK_U: bit = BIT_LIGHT; break;
            case VK_I: bit = BIT_HEAVY; break;
            case VK_O: bit = BIT_SEIZE; break;
            case VK_P: bit = BIT_ULTIMATE; break;
            case VK_Q:
                qDown = pressed;
                if (qDown || eDown) mask |= BIT_TAG;
                else mask &= unchecked((ushort)~BIT_TAG);
                return;
            case VK_E:
                eDown = pressed;
                if (qDown || eDown) mask |= BIT_TAG;
                else mask &= unchecked((ushort)~BIT_TAG);
                return;
            default:
                return;
        }
        if (pressed) mask |= bit;
        else mask &= unchecked((ushort)~bit);
    }

    private void SendState()
    {
        ushort flags = (ushort)(_pairStage == 2 ? 1 : 0);
        _packet[4] = (byte)(_p1Mask & 0xFF);
        _packet[5] = (byte)((_p1Mask >> 8) & 0xFF);
        _packet[6] = (byte)(_p2Mask & 0xFF);
        _packet[7] = (byte)((_p2Mask >> 8) & 0xFF);
        _packet[8] = (byte)(flags & 0xFF);
        _packet[9] = (byte)((flags >> 8) & 0xFF);
        try
        {
            _udp.Send(_packet, _packet.Length, _endpoint);
        }
        catch
        {
            // Ignore transient loopback send errors
        }
    }

    public static void Run(int port)
    {
        GunarokDualKeyboardBridge bridge = new GunarokDualKeyboardBridge(port);
        Application.Run();
        GC.KeepAlive(bridge);
    }
}
'@

Add-Type -TypeDefinition $csharpCode -ReferencedAssemblies System.Windows.Forms, System.Drawing
[GunarokDualKeyboardBridge]::Run(47291)
