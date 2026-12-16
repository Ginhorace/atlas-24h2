# Deploys the playbook Executables folder to C:\Windows\AtlasModules.
# Corresponds to writeStatus: "Copying files" in custom.yml.
$windir = [Environment]::GetFolderPath('Windows')
$target = Join-Path $windir 'AtlasModules'

# cwd is the playbook Executables folder (exeDir). Deploy its contents as
# C:\Windows\AtlasModules, so every $windir\AtlasModules reference keeps working.
Remove-Item -LiteralPath $target -Force -Recurse -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $target -Force | Out-Null

# AtlasDesktop is legacy and is never deployed.
Get-ChildItem -LiteralPath '.' -Force |
    Where-Object { $_.Name -ne 'AtlasDesktop' } |
    Copy-Item -Destination $target -Recurse -Force
if (!$?) { exit 2 }
