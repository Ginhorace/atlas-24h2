# Security domain - settings that live under "7. Security".
# Returns one hashtable; the engine merges and validates it.

@{

    Vbs = @{
        Group     = 'Security'
        Label       = '内核隔离（VBS）'
        Description = '启用或关闭基于虚拟化的安全（核心隔离与内存完整性）；安装默认关闭。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Disabled'
        AutoApply = $false
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard' -Name 'EnableVirtualizationBasedSecurity' -ErrorAction SilentlyContinue).EnableVirtualizationBasedSecurity
            if ($v -eq 1) { 'Enabled' } else { 'Disabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Name = 'Enabled'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'; Name = 'EnableVirtualizationBasedSecurity'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Name = 'Enabled'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard'; Name = 'EnableVirtualizationBasedSecurity'; Value = 1; Type = 'DWord' }
            )
        }
    }

    HideAppBrowserControl = @{
        Group     = 'Security'
        Label       = '应用和浏览器控制设置页'
        Description = '在 Windows 安全中心隐藏或显示应用和浏览器控制页面。'
        Modes     = @('Hidden', 'Shown')
        Default   = 'Hidden'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\App and Browser protection' -Name 'UILockdown' -ErrorAction SilentlyContinue).UILockdown
            if ($v -eq 1) { 'Hidden' } else { 'Shown' }
        }
        Registry  = @{
            'Hidden' = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\App and Browser protection'; Name = 'UILockdown'; Value = 1; Type = 'DWord' }
            )
            'Shown'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender Security Center\App and Browser protection'; Name = 'UILockdown'; Remove = $true }
            )
        }
    }

    SecurityHealthTray = @{
        Group     = 'Security'
        Label       = '安全中心托盘图标'
        Description = '移除或显示任务栏中的 Windows 安全中心托盘图标。'
        Modes     = @('Removed', 'Shown')
        Default   = 'Removed'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run' -Name 'SecurityHealth' -ErrorAction SilentlyContinue).SecurityHealth
            if ($null -eq $v) { 'Removed' } else { 'Shown' }
        }
        Registry  = @{
            'Removed' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Name = 'SecurityHealth'; Remove = $true }
            )
            'Shown'   = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; Name = 'SecurityHealth'; Value = '%windir%\system32\SecurityHealthSystray.exe'; Type = 'ExpandString' }
            )
        }
    }

    FaultTolerantHeap = @{
        Group     = 'Security'
        Label       = '容错堆（FTH）'
        Description = '禁用或启用错误容忍堆；安装期由 yml 重置 FTH 状态。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        # Install-time writes are handled by tweaks/performance.yml (FTH)
        AutoApply = $false
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\FTH' -Name 'Enabled' -ErrorAction SilentlyContinue).Enabled
            if ($v -eq 1) { 'Enabled' } else { 'Disabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\FTH'; Name = 'Enabled'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\FTH'; Name = 'Enabled'; Value = 1; Type = 'DWord' }
            )
        }
    }

    Mitigations = @{
        Group     = 'Security'
        Label       = 'CPU 缓解措施'
        Description = '使用 Windows 默认缓解措施，或关闭、开启全部 Spectre 等缓解。'
        Modes     = @('WindowsDefault', 'AllOff', 'AllOn')
        Default   = 'WindowsDefault'
        AutoApply = $false
        Detect    = {
            $mm = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management' -Name 'FeatureSettingsOverride' -ErrorAction SilentlyContinue).FeatureSettingsOverride
            $prot = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -Name 'ProtectionMode' -ErrorAction SilentlyContinue).ProtectionMode
            if ($mm -eq 3) { 'AllOff' }
            elseif ($null -ne $mm) { 'AllOn' }
            elseif ($prot -eq 1) { 'WindowsDefault' }
            else { $null }
        }
        Apply     = {
            param([string] $Mode)

            $session = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
            $memory  = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management'
            $kernel  = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'

            if ($Mode -eq 'WindowsDefault') {
                @('FeatureSettingsOverride', 'FeatureSettingsOverrideMask') | ForEach-Object {
                    Remove-ItemProperty -Path $memory -Name $_ -ErrorAction SilentlyContinue
                }
                @('DisableExceptionChainValidation', 'MitigationAuditOptions', 'MitigationOptions') | ForEach-Object {
                    Remove-ItemProperty -Path $kernel -Name $_ -ErrorAction SilentlyContinue
                }
                Remove-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Virtualization' -Name 'MinVmVersionForCpuBasedMitigations' -ErrorAction SilentlyContinue
                Set-AtlasRegistryValue -Path $session -Name 'ProtectionMode' -Value 1 -Type DWord
                Start-Process -FilePath 'bcdedit.exe' -ArgumentList '/set','nx','OptIn' -WindowStyle Hidden -Wait
                return
            }

            if ($Mode -eq 'AllOff') {
                Set-AtlasRegistryValue -Path $memory -Name 'FeatureSettingsOverride' -Value 3 -Type DWord
                Set-AtlasRegistryValue -Path $memory -Name 'FeatureSettingsOverrideMask' -Value 3 -Type DWord
                Set-AtlasRegistryValue -Path $kernel -Name 'DisableExceptionChainValidation' -Value 1 -Type DWord
                try { Set-ProcessMitigation -System -Disable CFG -ErrorAction Stop } catch { }
                $maskTarget = '2'
                Start-Process -FilePath 'bcdedit.exe' -ArgumentList '/set','nx','OptIn' -WindowStyle Hidden -Wait
            }
            else {
                $cpu = 0
                $name = (Get-CimInstance -ClassName Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1).Name
                if ($name -match 'AMD') { $cpu = 64 }
                Set-AtlasRegistryValue -Path $memory -Name 'FeatureSettingsOverride' -Value $cpu -Type DWord
                Set-AtlasRegistryValue -Path $memory -Name 'FeatureSettingsOverrideMask' -Value 3 -Type DWord
                Set-AtlasRegistryValue -Path $kernel -Name 'DisableExceptionChainValidation' -Value 0 -Type DWord
                try { Set-ProcessMitigation -System -Enable CFG -ErrorAction Stop } catch { }
                Set-AtlasRegistryValue -Path $session -Name 'ProtectionMode' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Virtualization' -Name 'MinVmVersionForCpuBasedMitigations' -Value '1.0' -Type String
                Start-Process -FilePath 'bcdedit.exe' -ArgumentList '/set','nx','AlwaysOn' -WindowStyle Hidden -Wait
                $maskTarget = '1'
            }

            $raw = (Get-ItemProperty -Path $kernel -Name 'MitigationAuditOptions' -ErrorAction SilentlyContinue).MitigationAuditOptions
            if ($raw) {
                $hex = ($raw | ForEach-Object { $_.ToString('x2') }) -join ''
                $hex = [regex]::Replace($hex, '[0-2]', $script:maskTarget)
                $bytes = New-Object byte[] ($hex.Length / 2)
                for ($i = 0; $i -lt $bytes.Length; $i++) {
                    $bytes[$i] = [Convert]::ToByte($hex.Substring($i * 2, 2), 16)
                }
                Set-AtlasRegistryValue -Path $kernel -Name 'MitigationAuditOptions' -Value $bytes -Type Binary
                Set-AtlasRegistryValue -Path $kernel -Name 'MitigationOptions' -Value $bytes -Type Binary
            }

            if ($Mode -eq 'AllOff') {
                Set-AtlasRegistryValue -Path $session -Name 'ProtectionMode' -Value 0 -Type DWord
            }
        }
    }

}
