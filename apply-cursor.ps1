# Applies the Cinnamoroll cursor scheme for the current Windows user.
# HKCU only - no administrator rights needed.
param(
    [int]$Scale = 5,     # pointer size step 1..15  (5 = 64 px, 9 = 96 px)
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot

# ---------- where the cursor files will live ----------
# %LOCALAPPDATA% always exists and is writable, so the scheme also works when the
# package itself sits on a read-only share or inside a zip preview folder.
$dest = Join-Path $env:LOCALAPPDATA 'CinnamorollCursor'

$map = [ordered]@{
    'Arrow'       = 'Normal.cur'
    'Help'        = 'Help.cur'
    'AppStarting' = 'Working.cur'
    'Wait'        = 'Busy.cur'
    'Crosshair'   = 'Precision.cur'
    'IBeam'       = 'Text.cur'
    'NWPen'       = 'Handwriting.cur'
    'No'          = 'Unavailable.cur'
    'SizeAll'     = 'Move.cur'
    'SizeNESW'    = 'Diagonal.cur'
    'SizeNS'      = 'Vertical.cur'
    'SizeNWSE'    = 'Diagonal2.cur'
    'SizeWE'      = 'Horizontal.cur'
    'UpArrow'     = 'Alternate.cur'
    'Hand'        = 'Link.cur'
    'Person'      = 'Extra.cur'
    'Pin'         = 'Link.cur'
}
$order = 'Arrow','Help','AppStarting','Wait','Crosshair','IBeam','NWPen','No','SizeAll',
         'SizeNESW','SizeNS','SizeNWSE','SizeWE','UpArrow','Hand','Person','Pin'
# pointer size step -> pixel size Windows uses for the cursor
$sizes = @(32, 40, 48, 56, 64, 72, 80, 88, 96, 104, 112, 128, 144, 192, 240)

# ---------- 1. copy the .cur files ----------
New-Item -ItemType Directory -Force -Path $dest | Out-Null
$missing = @()
foreach ($file in ($map.Values | Select-Object -Unique)) {
    $p = Join-Path $src $file
    if (Test-Path -LiteralPath $p) {
        Copy-Item -LiteralPath $p -Destination $dest -Force
    } else {
        $missing += $file
    }
}
if ($missing.Count -gt 0) {
    throw ('Cursor files are missing next to apply-cursor.ps1: ' + ($missing -join ', '))
}

# ---------- 2. remember the current settings (only the first run) ----------
$backupDir = $null
foreach ($candidate in @((Join-Path $dest 'backup'), (Join-Path $src 'backup'))) {
    try {
        New-Item -ItemType Directory -Force -Path $candidate -ErrorAction Stop | Out-Null
        $probe = Join-Path $candidate '.writetest'
        Set-Content -LiteralPath $probe -Value 'ok' -ErrorAction Stop
        Remove-Item -LiteralPath $probe -Force -ErrorAction SilentlyContinue
        $backupDir = $candidate
        break
    } catch { }
}
if (-not $backupDir) { $backupDir = $dest }

$bkCursors = Join-Path $backupDir 'cursors-before-install.reg'
$bkA11y    = Join-Path $backupDir 'accessibility-before-install.reg'
if (-not (Test-Path -LiteralPath $bkCursors)) {
    & reg.exe export 'HKCU\Control Panel\Cursors' "$bkCursors" /y | Out-Null
}
if (-not (Test-Path -LiteralPath $bkA11y)) {
    & reg.exe export 'HKCU\Software\Microsoft\Accessibility' "$bkA11y" /y | Out-Null
}

# ---------- 3. point every cursor role at the new files ----------
$key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Control Panel\Cursors')
foreach ($name in $map.Keys) {
    $key.SetValue($name, (Join-Path $dest $map[$name]), [Microsoft.Win32.RegistryValueKind]::ExpandString)
}
$key.SetValue('', 'Cinnamoroll', [Microsoft.Win32.RegistryValueKind]::String)
$key.SetValue('Scheme Source', 2, [Microsoft.Win32.RegistryValueKind]::DWord)
$key.Close()

# register the scheme so it also appears in Control Panel > Mouse > Pointers
$schemes = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Control Panel\Cursors\Schemes')
$schemes.SetValue('Cinnamoroll', (($order | ForEach-Object { Join-Path $dest $map[$_] }) -join ','),
                  [Microsoft.Win32.RegistryValueKind]::String)
$schemes.Close()

# ---------- 4. pointer size ----------
$step = [Math]::Min([Math]::Max($Scale, 1), 15)
$acc = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\Microsoft\Accessibility')
$acc.SetValue('CursorSize', $step, [Microsoft.Win32.RegistryValueKind]::DWord)
$acc.Close()
$c2 = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Control Panel\Cursors')
$c2.SetValue('CursorBaseSize', $sizes[$step - 1], [Microsoft.Win32.RegistryValueKind]::DWord)
$c2.Close()

# ---------- 5. ask Windows to reload the cursors ----------
$sig = @'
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
        SendMessageTimeout((IntPtr)0xffff, 0x001A, IntPtr.Zero, "Software\\Microsoft\\Accessibility", 2, 1000, out r);
    }
}
'@
if (-not ('DshCursors' -as [type])) { Add-Type -TypeDefinition $sig | Out-Null }
[DshCursors]::Reload()
& rundll32.exe user32.dll,UpdatePerUserSystemParameters 2>$null

if (-not $Quiet) {
    Write-Host ''
    Write-Host '  Done. The Cinnamoroll cursors are now active.'
    Write-Host ("  Files: {0}" -f $dest)
    Write-Host '  If a window still shows the old pointer, move the mouse over it or sign out and back in.'
    Write-Host '  (Windows only re-reads the pointer SIZE after you sign out and in again.)'
    Write-Host '  To go back to the Windows pointers, run uninstall.bat.'
}
