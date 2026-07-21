param(
    [Parameter(Mandatory = $true)]
    [string]$ExecutablePath
)

$ErrorActionPreference = 'Stop'

$executable = (Resolve-Path -LiteralPath $ExecutablePath).Path
$classesRoot = 'HKCU:\Software\Classes'
$progId = Join-Path $classesRoot 'MamaSync.Document'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'

New-Item -Path $runKey -Force | Out-Null
New-ItemProperty `
    -Path $runKey `
    -Name 'MamaSync' `
    -Value ('"{0}" --autostart' -f $executable) `
    -PropertyType String `
    -Force | Out-Null

New-Item -Path $progId -Force | Out-Null
Set-Item -Path $progId -Value 'MamaSync Document'
New-ItemProperty -Path $progId -Name 'CanUseForDirectory' -Value '' -PropertyType String -Force | Out-Null

$defaultIcon = Join-Path $progId 'DefaultIcon'
New-Item -Path $defaultIcon -Force | Out-Null
Set-Item -Path $defaultIcon -Value ('"{0}",0' -f $executable)

$shell = Join-Path $progId 'shell'
New-Item -Path $shell -Force | Out-Null
Set-Item -Path $shell -Value 'open'

$open = Join-Path $shell 'open'
New-Item -Path $open -Force | Out-Null
Set-Item -Path $open -Value 'Open with MamaSync'

$command = Join-Path $open 'command'
New-Item -Path $command -Force | Out-Null
Set-Item -Path $command -Value ('"{0}" "%1"' -f $executable)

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
Write-Host "Registered MamaSync folder documents and launch at login for $executable"
