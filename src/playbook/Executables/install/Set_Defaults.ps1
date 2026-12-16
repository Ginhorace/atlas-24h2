if (!([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
  Start-Process powershell.exe "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs; exit
}

$windir = [Environment]::GetFolderPath('Windows')
& "$windir\AtlasModules\initPowerShell.ps1"
Import-Module "$windir\AtlasModules\Scripts\Modules\Settings\Settings.psm1" -Force

# Applies every setting whose AutoApply is $true. One process instead of
# 52 individual cmd launches; failures are logged and the exit code reflects them.
exit (Invoke-AtlasDefaults)
