#Requires -RunAsAdministrator

Import-Module "$([Environment]::GetFolderPath('Windows'))\AtlasModules\Scripts\Modules\Settings\Settings.psm1" -Force

# Enable network items
Enable-NetAdapterBinding -Name "*" -ComponentID ms_msclient, ms_server, ms_lltdio, ms_rspndr | Out-Null

# Enable Network Discovery services and its dependencies
Set-AtlasSetting -Name NetworkDiscovery -Mode Enabled

# Enable NetBios over TCP/IP
$interfaces = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Services\NetBT\Parameters\Interfaces" -Recurse | Where-Object { $_.GetValue("NetbiosOptions") -ne $null }
foreach ($interface in $interfaces) {
    Set-ItemProperty -Path $interface.PSPath -Name "NetbiosOptions" -Value 2 | Out-Null
}

# Enable NetBIOS service
sc.exe config NetBT start=system | Out-Null

# Set network profile to 'Private Network'
Get-NetConnectionProfile | Set-NetConnectionProfile -NetworkCategory Private

# Enable network discovery firewall rules
Get-NetFirewallRule | Where-Object {
    # File and Printer Sharing, Network Discovery
    ($_.Group -eq "@FirewallAPI.dll,-28502" -or $_.Group -eq "@FirewallAPI.dll,-32752") -or
    ($_.DisplayGroup -eq "File and Printer Sharing" -or $_.DisplayGroup -eq "Network Discovery") -and
    $_.Profile -like "*Private*"
} | Enable-NetFirewallRule

# Set up network connected devices automatically
$autoSetupKey = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\NcdAutoSetup\Private"
if (-not (Test-Path -LiteralPath $autoSetupKey)) { New-Item -Path $autoSetupKey -Force | Out-Null }
New-ItemProperty -Path $autoSetupKey -Name "AutoSetup" -Value 1 -PropertyType DWord -Force | Out-Null

Set-AtlasSetting -Name NetworkNavigationPane -Mode Enabled
Set-AtlasSetting -Name GiveAccessToMenu -Mode Enabled

Write-Host "`nCompleted! " -ForegroundColor Green -NoNewLine
Write-Host "You'll need to restart to apply the changes." -ForegroundColor Yellow
exit
