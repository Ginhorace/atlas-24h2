# Lock the Windows Update feature version (disable feature updates).
$os = Get-CimInstance -Class Win32_OperatingSystem
$product = if ($os.Caption -match '11') { 'Windows 11' } else { 'Windows 10' }
$ver = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').DisplayVersion

$wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
if (-not (Test-Path -LiteralPath $wu)) { New-Item -Path $wu -Force | Out-Null }
New-ItemProperty -Path $wu -Name 'ProductVersion' -Value $product -PropertyType String -Force
New-ItemProperty -Path $wu -Name 'TargetReleaseVersion' -Value $ver -PropertyType String -Force
