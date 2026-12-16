# Removes YourPhone via PowerShell (AME removal breaks Cross Device Experience
# Host) and deprovisions packages that were removed during the run so they don't
# get reinstalled.
# Remove YourPhone
Get-AppxPackage Microsoft.YourPhone* | Remove-AppxPackage
Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq 'Microsoft.YourPhone' } | Remove-AppxProvisionedPackage -Online

# Deprovision packages that were removed (diff against the pre-run list)
$a = "$([Environment]::GetFolderPath('Windows'))\AtlasModules\AtlasPackagesOld.txt"
(diff (gc $a) ((Get-AppxPackage).PackageFamilyName)).InputObject |
    Foreach-Object { New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned" -Name $_ -Force }
Remove-Item $a -Force
