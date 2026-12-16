if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
  Start-Process powershell.exe "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs; exit
}

$windir = [Environment]::GetFolderPath('Windows')
& "$windir\AtlasModules\initPowerShell.ps1"
Import-Module "$windir\AtlasModules\Scripts\Modules\Settings\Settings.psm1" -Force

if (!(Test-Path "$windir\AtlasModules")) {
    Write-Host "Atlas was about to configure user settings, but its files weren't found. :(" -ForegroundColor Red
    exit 1
}

$title = 'Preparing Atlas user settings...'
$Host.UI.RawUI.WindowTitle = $title
Write-Host $title -ForegroundColor Yellow
Write-Host $('-' * ($title.length + 3)) -ForegroundColor Yellow
Write-Host "You'll be logged out in 10 to 20 seconds, and once you login again, your new account will be ready for use."

# Disable Windows 11 context menu & 'Gallery' in File Explorer
if ([System.Environment]::OSVersion.Version.Build -ge 22000) {
    Set-AtlasSetting -Name OldContextMenu -Mode Old
    Set-AtlasSetting -Name Gallery -Mode Disabled
}

# Disable 'Network' in navigation pane
Set-AtlasSetting -Name NetworkNavigationPane -Mode Disabled

# Disable Automatic Folder Discovery
Set-AtlasSetting -Name AutomaticFolderDiscovery -Mode Disabled

# Set visual effects
Set-AtlasSetting -Name VisualEffects -Mode Atlas

# Taskbar pins are intentionally NOT configured: pins are left to the user
# (Directory Opus is used instead of File Explorer here).
Set-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" -Name "SearchboxTaskbarMode" -Value 0

# Leave
Start-Sleep 5
logoff
