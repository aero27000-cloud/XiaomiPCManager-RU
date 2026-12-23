# Keeps the Xiaomi PC Manager taskbar caption in English: the WPF window title comes from
# compiled XAML as the Chinese name, so re-set it to "Xiaomi PC Manager" whenever it appears.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class W32Title {
  [DllImport("user32.dll", CharSet = CharSet.Unicode)]
  public static extern bool SetWindowText(IntPtr h, string s);
}
'@
$title = 'Xiaomi PC Manager'
while ($true) {
  $procs = Get-Process XiaomiPCManager -ErrorAction SilentlyContinue
  foreach ($p in $procs) {
    try {
      if ($p.MainWindowHandle -ne 0) {
        $t = $p.MainWindowTitle
        if ($t -and ($t -match '[\u4e00-\u9fff]')) { [void][W32Title]::SetWindowText($p.MainWindowHandle, $title) }
      }
    } catch { }
  }
  Start-Sleep -Seconds 2
}
