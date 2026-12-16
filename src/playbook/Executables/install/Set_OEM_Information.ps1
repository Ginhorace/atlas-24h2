# Sets OEM information to the Atlas version and support links.
$version = 'v0.5.7'

Write-Output 'Setting boot entry name...'
bcdedit /set description "AtlasOS $(('10', '11')[[int]([System.Environment]::OSVersion.Version.Build -ge 22000)]) $version"

Write-Output 'Setting other versioned OEM information...'
$reportedVer = "Atlas Playbook $version"
# Shows in Settings
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\OEMInformation' -Name 'Model' -Value $reportedVer -Force
# Shows in winver
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -Name 'RegisteredOrganization' -Value $reportedVer -Force
