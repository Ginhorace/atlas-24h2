# Adds the AtlasModules folders to the machine PATH.
# Corresponds to writeStatus: "Setting the environment" in atlas\start.yml.
function Add-ToPath ([array]$Paths) {
    $machine = [System.EnvironmentVariableTarget]::Machine
    $separator = [IO.Path]::PathSeparator

    $Paths | ForEach-Object {
        if (!(Test-Path $_ -PathType Container)) {
            Write-Error "Path '$_' doesn't exist as a container."
        }
    }

    $newPath = @()
    $newPath += [Environment]::GetEnvironmentVariable('PATH', $machine) -split $separator
    if ($newPath.Count -eq 0) { Write-Warning 'The PATH variable is currently empty.' }
    $newPath += $Paths
    $newPath = $newPath | Where-Object { $_ } | Select-Object -Unique

    [Environment]::SetEnvironmentVariable('PATH', "$($newPath -join $separator)", $machine)
}

$modulesPath = "$([Environment]::GetFolderPath('Windows'))\AtlasModules"
Add-ToPath "$modulesPath", "$modulesPath\Tools", "$modulesPath\Scripts"
