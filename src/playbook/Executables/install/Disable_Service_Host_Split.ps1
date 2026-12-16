# Disables Service Host splitting for lower RAM usage and process count,
# excluding XBOX services to fix issues with Game Bar.
Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' |
    Where-Object { $_.Name -notmatch 'Xbl|Xbox' } |
    Foreach-Object {
        if ($null -ne (Get-ItemProperty -Path "Registry::$_" -EA 0).Start) {
            New-ItemProperty -Path "Registry::$_" -Name 'SvcHostSplitDisable' -Value 1 -PropertyType DWord -Force -EA 0 | Out-Null
        }
    }
