$ErrorActionPreference = 'Stop'

$progId = 'HKCU:\Software\Classes\MamaSync.Document'
if (Test-Path -LiteralPath $progId) {
    Remove-Item -LiteralPath $progId -Recurse -Force
}

$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
if (Get-ItemProperty -Path $runKey -Name 'MamaSync' -ErrorAction SilentlyContinue) {
    Remove-ItemProperty -Path $runKey -Name 'MamaSync'
}

if (-not ('MamaSync.NativeMethods' -as [type])) {
    Add-Type -TypeDefinition @'
namespace MamaSync {
    using System;
    using System.Runtime.InteropServices;

    public static class NativeMethods {
        [DllImport("shell32.dll")]
        public static extern void SHChangeNotify(
            uint eventId,
            uint flags,
            IntPtr item1,
            IntPtr item2
        );
    }
}
'@
}

[MamaSync.NativeMethods]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
Write-Host 'Unregistered MamaSync folder documents and launch at login.'
