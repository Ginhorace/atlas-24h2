# Apply tweaks' HKCU settings to the Default User hive.
# HKCU paths are extracted from the tweaks yml with a regex (no network needed).

$configurationFolder = Join-Path $PSScriptRoot "..\..\Configuration\tweaks"

$RegistryPaths = Get-ChildItem -Path $configurationFolder -Filter *.yml -Recurse |
    Get-Content -Raw |
    ForEach-Object { [regex]::Matches($_, "path:\s*'HKCU\\([^']+)'") } |
    ForEach-Object { $_.Groups[1].Value } |
    Select-Object -Unique

foreach ($path in $RegistryPaths) {
    $source = "Registry::HKCU\$path"
    $destination = "Registry::HKU\AME_UserHive_Default\$path"
    $values = Get-ItemProperty -Path $source -ErrorAction SilentlyContinue
    if ($values) {
        foreach ($property in $values.PSObject.Properties) {
            if ($property.Name -ne "PSPath" -and $property.Name -ne "PSParentPath" -and $property.Name -ne "PSChildName" -and $property.Name -ne "PSDrive" -and $property.Name -ne "PSProvider") {
                if (-not (Test-Path $destination)) {
                    New-Item -Path $destination -Force | Out-Null
                }
                if (-not ((Get-ItemProperty $destination -ErrorAction SilentlyContinue).PSObject.Properties.Name -contains $property.Name)) {
                    New-ItemProperty -Path $destination -Name $property.Name -Value $property.Value | Out-Null
                }
                else {
                    Set-ItemProperty -Path $destination -Name $property.Name -Value $property.Value
                }
            }
        }
    }
}
