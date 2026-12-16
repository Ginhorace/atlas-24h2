# Install/uninstall Atlas CBS component packages.
# Wraps Scripts\Package_Install.ps1 with a simpler -Mode switch so the yml
# doesn't need nested quoting.
param(
    [ValidateSet('Defender', 'NoDefender')]
    [string]$Mode
)

if ([string]::IsNullOrWhiteSpace($Mode)) { throw 'Install_Atlas_Packages.ps1: 缺少 -Mode (Defender/NoDefender)' }

$windir = [Environment]::GetFolderPath('Windows')
$packageInstall = "$windir\AtlasModules\Scripts\Package_Install.ps1"

if ($Mode -eq 'Defender') {
    # Install NoDefender + NoTelemetry packages (disables Defender)
    & $packageInstall -InstallPackages @('*Z-Atlas-NoDefender-Package*', '*Z-Atlas-NoTelemetry-Package*') -NoInteraction
} else {
    # Install NoTelemetry, uninstall NoDefender (keeps Defender)
    & $packageInstall -InstallPackages @('*Z-Atlas-NoTelemetry-Package*') -UninstallPackages @('*Z-Atlas-NoDefender-Package*') -NoInteraction
}
