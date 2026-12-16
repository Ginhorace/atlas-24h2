$windir = [Environment]::GetFolderPath('Windows')
& "$windir\AtlasModules\initPowerShell.ps1"

Write-Title "Creating Desktop & Start Menu shortcuts..."

# Single manual entry point: Atlas Settings.
$entry = "$windir\AtlasModules\Scripts\AtlasSettings.ps1"
$defaultShortcut = "$(Get-UserPath)\Atlas Settings.lnk"

$ws = New-Object -ComObject WScript.Shell
$sc = $ws.CreateShortcut($defaultShortcut)
$sc.TargetPath = "$windir\System32\WindowsPowerShell\v1.0\powershell.exe"
$sc.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$entry`""
$sc.IconLocation = "$windir\AtlasModules\Other\atlas-folder.ico,0"
$sc.Save()

# Copy shortcut to every user
foreach ($userKey in (Get-RegUserPaths -NoDefault).PsPath) {
    $folders = Get-ItemProperty -path "$userKey\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders"
    $deskPath = $folders.Desktop
    if (Test-Path $deskPath -PathType Container) {
        Write-Output "Copying Desktop shortcut for '$userKey'..."
        Copy-Item $defaultShortcut -Destination $deskPath -Force
    } else {
        Write-Error "Desktop path not found for '$userKey', shortcuts can't be copied."
    }
}

# Start menu shortcut
Copy-Item $defaultShortcut -Destination "$([Environment]::GetFolderPath('CommonStartMenu'))\Programs" -Force
