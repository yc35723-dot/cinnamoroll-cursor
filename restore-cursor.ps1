# Restores the Windows default pointers for the current user (HKCU only, no admin needed).
param(
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot

$reloadSig = @'
using System;
using System.Runtime.InteropServices;
public class DshCursors {
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool SystemParametersInfo(uint action, uint param, IntPtr vparam, uint winIni);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, string lParam, uint flags, uint timeout, out IntPtr result);
    public static void Reload() {
        SystemParametersInfo(0x0057, 0, IntPtr.Zero, 0x0001 | 0x0002);
        SystemParametersInfo(0x0057, 0, IntPtr.Zero, 0);
        IntPtr r;
        SendMessageTimeout((IntPtr)0xffff, 0x001A, IntPtr.Zero, "Control Panel\\Cursors", 2, 1000, out r);
    }
}
'@
if (-not ('DshCursors' -as [type])) { Add-Type -TypeDefinition $reloadSig | Out-Null }

$bkCursors = $null
$bkA11y = $null
foreach ($dir in @((Join-Path $env:LOCALAPPDATA 'CinnamorollCursor\backup'), (Join-Path $src 'backup'))) {
    if (Test-Path -LiteralPath (Join-Path $dir 'cursors-before-install.reg')) {
        $bkCursors = Join-Path $dir 'cursors-before-install.reg'
        $bkA11y = Join-Path $dir 'accessibility-before-install.reg'
        break
    }
}

if ($bkCursors -and (Test-Path -LiteralPath $bkCursors)) {
    # best case: put back exactly what this machine had before install
    & reg.exe import "$bkCursors" | Out-Null
    if (Test-Path -LiteralPath $bkA11y) { & reg.exe import "$bkA11y" | Out-Null }
} else {
    # no backup (e.g. files copied to a fresh PC): rebuild the Windows Aero defaults
    $sys = Join-Path $env:SystemRoot 'cursors'
    $aero = [ordered]@{
        'Arrow'       = 'aero_arrow.cur'
        'Help'        = 'aero_helpsel.cur'
        'AppStarting' = 'aero_working.ani'
        'Wait'        = 'aero_busy.ani'
        'Crosshair'   = ''
        'IBeam'       = ''
        'NWPen'       = 'aero_pen.cur'
        'No'          = 'aero_unavail.cur'
        'SizeAll'     = 'aero_move.cur'
        'SizeNESW'    = 'aero_nesw.cur'
        'SizeNS'      = 'aero_ns.cur'
        'SizeNWSE'    = 'aero_nwse.cur'
        'SizeWE'      = 'aero_ew.cur'
        'UpArrow'     = 'aero_up.cur'
        'Hand'        = 'aero_link.cur'
        'Person'      = 'aero_person.cur'
        'Pin'         = 'aero_pin.cur'
    }
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Control Panel\Cursors')
    foreach ($name in $aero.Keys) {
        $v = if ($aero[$name]) { Join-Path $sys $aero[$name] } else { '' }
        $key.SetValue($name, $v, [Microsoft.Win32.RegistryValueKind]::ExpandString)
    }
    $key.SetValue('', 'Windows Aero', [Microsoft.Win32.RegistryValueKind]::String)
    $key.SetValue('Scheme Source', 2, [Microsoft.Win32.RegistryValueKind]::DWord)
    $key.SetValue('CursorBaseSize', 32, [Microsoft.Win32.RegistryValueKind]::DWord)
    $key.Close()

    $acc = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\Microsoft\Accessibility')
    $acc.SetValue('CursorSize', 1, [Microsoft.Win32.RegistryValueKind]::DWord)
    $acc.Close()
}

# drop the registered scheme so it cannot be picked again by accident
try {
    $sc = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Control Panel\Cursors\Schemes', $true)
    if ($sc) { $sc.DeleteValue('Cinnamoroll', $false); $sc.Close() }
} catch { }

# remove the copied cursor files
$dest = Join-Path $env:LOCALAPPDATA 'CinnamorollCursor'
if (Test-Path -LiteralPath $dest) {
    Remove-Item -LiteralPath $dest -Recurse -Force -ErrorAction SilentlyContinue
}
# and any backup this install left next to the scripts
if (Test-Path -LiteralPath (Join-Path $src 'backup')) {
    Remove-Item -LiteralPath (Join-Path $src 'backup') -Recurse -Force -ErrorAction SilentlyContinue
}

[DshCursors]::Reload()
& rundll32.exe user32.dll,UpdatePerUserSystemParameters 2>$null

if (-not $Quiet) {
    Write-Host ''
    Write-Host '  Done. The default Windows pointers are back.'
    Write-Host '  If a window still shows the Cinnamoroll pointer, move the mouse over it or sign out and back in.'
}
