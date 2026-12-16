[CmdletBinding()]
param (
    [Parameter()][Switch]$DisableAllVBS,
    [Parameter()][Switch]$EnableMemoryIntegrity
)

if (-not $DisableAllVBS -and -not $EnableMemoryIntegrity) {
    throw 'Config_VBS.ps1: 必须指定 -DisableAllVBS 或 -EnableMemoryIntegrity'
}

# https://learn.microsoft.com/en-us/windows/security/threat-protection/device-guard/enable-virtualization-based-protection-of-code-integrity#validate-enabled-vbs-and-memory-integrity-features

$memIntegrity = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity"
$kernelShadowStacks = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\KernelShadowStacks"
$credentialGuard = "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\CredentialGuard"

if ($DisableAllVBS) {
	Write-Warning "Disabling VBS features..."

	foreach ($p in $memIntegrity, "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa", "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard") {
		if (-not (Test-Path -LiteralPath $p)) { New-Item -Path $p -Force | Out-Null }
	}

	# Memory Integrity
	New-ItemProperty -Path $memIntegrity -Name "Enabled" -Value 0 -PropertyType DWORD -Force # Need to be forced since Windows 11 24H2

	# Kernel-mode Hardware-enforced Stack Protection (Windows 11 only)
	if (Test-Path $kernelShadowStacks) {
		New-ItemProperty -Path $kernelShadowStacks -Name "Enabled" -Value 0 -PropertyType DWORD -Force
		Remove-ItemProperty -Path $kernelShadowStacks -Name "ChangedInBootCycle" -EA 0
		Remove-ItemProperty -Path $kernelShadowStacks -Name "WasEnabledBy" -EA 0
	}

	# Credential Guard (Windows 11 only)
	if (Test-Path $credentialGuard) {
		New-ItemProperty -Path $credentialGuard -Name "Enabled" -Value 0 -PropertyType DWORD -Force
		Remove-ItemProperty -Path $credentialGuard -Name "ChangedInBootCycle" -EA 0
		Remove-ItemProperty -Path $credentialGuard -Name "WasEnabledBy" -EA 0
	}

	# LSA Protection (24H2 only)
	New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Lsa" -Name "RunAsPPL" -Value 0 -PropertyType DWORD -Force

	# VBS General setting (24H2 only) https://learn.microsoft.com/en-us/windows-hardware/customize/desktop/unattend/microsoft-windows-deviceguard-unattend-enablevirtualizationbasedsecurity
	New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -Name "EnableVirtualizationBasedSecurity" -Value 0 -PropertyType DWORD -Force
	exit
} elseif ($EnableMemoryIntegrity) {
	Write-Warning "Enabling memory integrity..."
	if (-not (Test-Path -LiteralPath $memIntegrity)) { New-Item -Path $memIntegrity -Force | Out-Null }
	New-ItemProperty -Path $memIntegrity -Name "Enabled" -Value 1 -PropertyType DWord -Force | Out-Null
	New-ItemProperty -Path $memIntegrity -Name "WasEnabledBy" -Value 2 -PropertyType DWord -Force | Out-Null
	exit
}
