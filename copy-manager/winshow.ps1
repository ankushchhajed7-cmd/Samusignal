# SAMUSIGNAL AI Copy Manager — apne MT5 ki khidki chhupao (0) / dikhao (5). Sirf in PID ki, sirf MT5 ki main khidki.
param([int]$cmd = 0, [string]$pids = '')
$src = @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
public static class SamuWin {
  public delegate bool EP(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(EP f, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint c);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  public static int Set(uint[] pids, int cmd) {
    HashSet<uint> set = new HashSet<uint>(pids); int n = 0;
    EnumWindows(delegate(IntPtr h, IntPtr l) {
      uint p; GetWindowThreadProcessId(h, out p);
      if (set.Contains(p) && GetWindow(h, 4) == IntPtr.Zero) {
        StringBuilder sb = new StringBuilder(256); GetClassName(h, sb, 256);
        if (sb.ToString().StartsWith("MetaQuotes::MetaTrader")) {
          bool v = IsWindowVisible(h);
          if ((cmd == 0 && v) || (cmd != 0 && !v)) { ShowWindow(h, cmd); n++; }
        }
      }
      return true;
    }, IntPtr.Zero);
    return n;
  }
}
"@
if (-not ([System.Management.Automation.PSTypeName]'SamuWin').Type) { Add-Type -TypeDefinition $src -Language CSharp }
$list = [uint32[]]@($pids -split ',' | Where-Object { $_ -match '^\d+$' })
if ($list.Count) { [SamuWin]::Set($list, $cmd) } else { 0 }
