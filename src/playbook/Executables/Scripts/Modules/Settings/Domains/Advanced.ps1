# Advanced domain - settings that live under "6. Advanced Configuration".
# Returns one hashtable; the engine merges and validates it.

function Get-AtlasBcdRaw {
    return ((bcdedit /enum '{current}' 2>$null) + (bcdedit /enum '{default}' 2>$null) + (bcdedit /enum '{globalsettings}' 2>$null)) -join "`n"
}

function Set-AtlasBcdValue {
    param([string[]] $Arguments)
    Start-Process -FilePath 'bcdedit.exe' -ArgumentList $Arguments -WindowStyle Hidden -Wait
}

@{

    BootLogo = @{
        Group     = 'Advanced'
        Label       = '开机启动 Logo'
        Description = '控制开机时是否显示 Windows 启动 Logo。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Disabled'
        AutoApply = $false
        Detect    = { if ((Get-AtlasBcdRaw) -match 'custom:16000067') { 'Enabled' } else { 'Disabled' } }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Enabled') { Set-AtlasBcdValue '/set','{globalsettings}','custom:16000067','true' }
            else { Set-AtlasBcdValue '/deletevalue','{globalsettings}','custom:16000067' }
        }
    }

    SpinningAnimations = @{
        Group     = 'Advanced'
        Label       = '开机转圈动画'
        Description = '启用或关闭开机启动时的旋转加载动画。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Disabled'
        AutoApply = $false
        Detect    = { if ((Get-AtlasBcdRaw) -match 'custom:16000069') { 'Enabled' } else { 'Disabled' } }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Enabled') { Set-AtlasBcdValue '/set','{globalsettings}','custom:16000069','true' }
            else { Set-AtlasBcdValue '/deletevalue','{globalsettings}','custom:16000069' }
        }
    }

    NewBootMenu = @{
        Group     = 'Advanced'
        Label       = '启动菜单样式'
        Description = '选择标准 Windows 启动菜单或传统文本启动菜单。'
        Modes     = @('Standard', 'Legacy')
        Default   = 'Standard'
        AutoApply = $false
        Detect    = {
            if ((Get-AtlasBcdRaw) -match 'bootmenupolicy\s+legacy') { 'Legacy' } else { 'Standard' }
        }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Legacy') { Set-AtlasBcdValue '/set','{default}','bootmenupolicy','legacy' }
            else { Set-AtlasBcdValue '/set','{default}','bootmenupolicy','standard' }
        }
    }

    AdvancedBootOptions = @{
        Group     = 'Advanced'
        Label       = '高级启动选项'
        Description = '开机时是否始终显示高级启动选项（F8 菜单）。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Disabled'
        AutoApply = $false
        Detect    = { if ((Get-AtlasBcdRaw) -match 'advancedoptions\s+Yes') { 'Enabled' } else { 'Disabled' } }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Enabled') { Set-AtlasBcdValue '/set','{globalsettings}','advancedoptions','true' }
            else { Set-AtlasBcdValue '/deletevalue','{globalsettings}','advancedoptions' }
        }
    }

    AutomaticRepair = @{
        Group     = 'Advanced'
        Label       = '自动修复'
        Description = '开机失败时是否自动进入启动修复。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $false
        Detect    = {
            if ((Get-AtlasBcdRaw) -match 'bootstatuspolicy\s+IgnoreAllFailures') { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Disabled') { Set-AtlasBcdValue '/set','{current}','bootstatuspolicy','IgnoreAllFailures' }
            else { Set-AtlasBcdValue '/set','{current}','bootstatuspolicy','DisplayAllFailures' }
        }
    }

    KernelParameters = @{
        Group     = 'Advanced'
        Label       = '内核启动参数编辑'
        Description = '开关启动时的内核参数编辑界面。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Disabled'
        AutoApply = $false
        Detect    = { if ((Get-AtlasBcdRaw) -match 'optionsedit\s+Yes') { 'Enabled' } else { 'Disabled' } }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Enabled') { Set-AtlasBcdValue '/set','{globalsettings}','optionsedit','true' }
            else { Set-AtlasBcdValue '/deletevalue','{globalsettings}','optionsedit' }
        }
    }

    HighestMode = @{
        Group     = 'Advanced'
        Label       = '最高显示模式'
        Description = '开机时使用最高显示模式。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Disabled'
        AutoApply = $false
        Detect    = { if ((Get-AtlasBcdRaw) -match 'highestmode\s+Yes') { 'Enabled' } else { 'Disabled' } }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Enabled') { Set-AtlasBcdValue '/set','{globalsettings}','highestmode','true' }
            else { Set-AtlasBcdValue '/deletevalue','{globalsettings}','highestmode' }
        }
    }

    Bluetooth = @{
        Group     = 'Advanced'
        Label       = '蓝牙'
        Description = '启用或禁用蓝牙服务与蓝牙设备。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Connectivity\AllowBluetooth' -Name 'value' -ErrorAction SilentlyContinue).value
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)

            $services = @('BluetoothUserService','BTAGService','BthA2dp','BthAvctpSvc','BthEnum','BthHFEnum','BthLEEnum','BthMini','BTHMODEM','BTHPORT','bthserv','BTHUSB','BthPan')
            $type = if ($Mode -eq 'Enabled') { 'Manual' } else { 'Disabled' }
            foreach ($svc in $services) {
                Set-Service -Name $svc -StartupType $type -ErrorAction SilentlyContinue
            }

            $val = if ($Mode -eq 'Enabled') { 2 } else { 0 }
            Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Connectivity\AllowBluetooth' -Name 'value' -Value $val -Type DWord

            $toggle = Join-Path $env:windir 'AtlasModules\Scripts\Toggle_Dev.cmd'
            if ($Mode -eq 'Enabled') {
                cmd.exe /c "call `"$toggle`" -Silent -Enable '*Bluetooth*'"
            } else {
                cmd.exe /c "call `"$toggle`" -Silent '*Bluetooth*'"
            }
        }
    }

    LanmanWorkstation = @{
        Group     = 'Advanced'
        Label       = 'SMB 客户端 / 服务端'
        Description = '启用或禁用 SMB 客户端与服务端；SmbDirect（RDMA）保持禁用。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $start = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\LanmanWorkstation' -Name 'Start' -ErrorAction SilentlyContinue).Start
            if ($start -eq 4) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)

            if ($Mode -eq 'Enabled') {
                Set-Service -Name 'KSecPkg' -StartupType Boot -ErrorAction SilentlyContinue
                Set-Service -Name 'LanmanServer' -StartupType Automatic -ErrorAction SilentlyContinue
                Set-Service -Name 'LanmanWorkstation' -StartupType Automatic -ErrorAction SilentlyContinue
                Set-Service -Name 'mrxsmb' -StartupType Manual -ErrorAction SilentlyContinue
                Set-Service -Name 'mrxsmb20' -StartupType Manual -ErrorAction SilentlyContinue
                Set-Service -Name 'rdbss' -StartupType System -ErrorAction SilentlyContinue
                Set-Service -Name 'srv2' -StartupType Manual -ErrorAction SilentlyContinue
                # SmbDirect (RDMA) stays disabled; start.yml disables the feature at install.
            } else {
                Set-Service -Name 'KSecPkg' -StartupType Disabled -ErrorAction SilentlyContinue
                Set-Service -Name 'LanmanServer' -StartupType Disabled -ErrorAction SilentlyContinue
                Set-Service -Name 'LanmanWorkstation' -StartupType Disabled -ErrorAction SilentlyContinue
                Set-Service -Name 'mrxsmb' -StartupType Disabled -ErrorAction SilentlyContinue
                Set-Service -Name 'mrxsmb20' -StartupType Disabled -ErrorAction SilentlyContinue
                Set-Service -Name 'rdbss' -StartupType Manual -ErrorAction SilentlyContinue
                Set-Service -Name 'srv2' -StartupType Disabled -ErrorAction SilentlyContinue
                Start-Process -FilePath 'dism.exe' -ArgumentList '/Online','/Disable-Feature','/FeatureName:SmbDirect','/NoRestart' -WindowStyle Hidden -Wait
            }
        }
    }

    NetworkDiscovery = @{
        Group     = 'Advanced'
        Label       = '网络发现服务'
        Description = '启用或禁用网络发现相关服务。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $s = Get-Service -Name FDResPub -ErrorAction SilentlyContinue
            if ($s -and $s.StartType -ne 'Disabled') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            $manual  = @('fdPHost', 'FDResPub', 'lmhosts', 'SSDPSRV', 'netman', 'NlaSvc')
            if ($Mode -eq 'Enabled') {
                Set-Service -Name 'eventlog' -StartupType Automatic -ErrorAction SilentlyContinue
                foreach ($svc in $manual) { Set-Service -Name $svc -StartupType Manual -ErrorAction SilentlyContinue }
            } else {
                foreach ($svc in @('fdPHost', 'FDResPub', 'lmhosts', 'SSDPSRV')) {
                    Set-Service -Name $svc -StartupType Disabled -ErrorAction SilentlyContinue
                }
            }
        }
    }

    MicrosoftStore = @{
        Group     = 'Advanced'
        Label       = 'Microsoft Store'
        Description = '启用或移除系统自带的 Microsoft Store 应用。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            if (Get-AppxPackage -Name Microsoft.WindowsStore -ErrorAction SilentlyContinue) { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Disabled') {
                Get-AppxPackage -AllUsers Microsoft.WindowsStore -ErrorAction SilentlyContinue | Remove-AppxPackage -ErrorAction SilentlyContinue
            } else {
                Get-AppxPackage -AllUsers Microsoft.WindowsStore -ErrorAction SilentlyContinue | ForEach-Object {
                    Add-AppxPackage -DisableDevelopmentMode -Register (Join-Path $_.InstallLocation 'AppXManifest.xml') -ErrorAction SilentlyContinue
                }
            }
        }
    }

    Printing = @{
        Group     = 'Advanced'
        Label       = '打印服务'
        Description = '禁用时关闭 Spooler 服务并隐藏打印入口；启用时恢复打印功能。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $s = Get-Service -Name Spooler -ErrorAction SilentlyContinue
            if ($s -and $s.StartType -ne 'Disabled') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)

            $fileTypes = @('batfile','cmdfile','docxfile','fonfile','htmlfile','inffile','inifile','JSEFile','otffile','pfmfile','regfile','rtffile','ttcfile','ttffile','txtfile','VBEFile','VBSFile','WSFFile')
            $appxShell = 'HKCR:\AppX4ztfk9wxr86nxmzzq47px0nh0e58b8fw\Shell'

            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path 'HKCR:\SystemFileAssociations\image\shell\print' -Name 'ProgrammaticAccessOnly' -Value '' -Type String -ErrorAction SilentlyContinue
                foreach ($t in $fileTypes) {
                    New-ItemProperty -Path "HKCR:\$t\shell\print" -Name 'ProgrammaticAccessOnly' -Value '' -PropertyType String -Force -ErrorAction SilentlyContinue
                }
                if ([Environment]::OSVersion.Version.Build -ge 22000) {
                    foreach ($shell in 'Print', 'PrintTo') {
                        New-ItemProperty -Path "$appxShell\$shell" -Name 'LegacyDisable' -Value '' -PropertyType String -Force -ErrorAction SilentlyContinue
                        New-ItemProperty -Path "$appxShell\$shell" -Name 'ProgrammaticAccessOnly' -Value '' -PropertyType String -Force -ErrorAction SilentlyContinue
                        New-ItemProperty -Path "$appxShell\$shell" -Name 'HideBasedOnVelocityId' -Value 6527944 -PropertyType DWord -Force -ErrorAction SilentlyContinue
                    }
                }
                Set-Service -Name Spooler -StartupType Disabled -ErrorAction SilentlyContinue
                Set-Service -Name PrintWorkFlowUserSvc -StartupType Disabled -ErrorAction SilentlyContinue
                foreach ($f in 'Printing-Foundation-Features','Printing-Foundation-InternetPrinting-Client','Printing-XPSServices-Features','Printing-PrintToPDFServices-Features') {
                    Start-Process -FilePath 'dism.exe' -ArgumentList '/Online','/Disable-Feature',"/FeatureName:$f",'/NoRestart' -WindowStyle Hidden -Wait
                }
            }
            else {
                Remove-ItemProperty -Path 'HKCR:\SystemFileAssociations\image\shell\print' -Name 'ProgrammaticAccessOnly' -ErrorAction SilentlyContinue
                foreach ($t in $fileTypes) {
                    Remove-ItemProperty -Path "HKCR:\$t\shell\print" -Name 'ProgrammaticAccessOnly' -ErrorAction SilentlyContinue
                }
                if ([Environment]::OSVersion.Version.Build -ge 22000) {
                    foreach ($shell in 'Print', 'PrintTo') {
                        @('LegacyDisable', 'ProgrammaticAccessOnly', 'HideBasedOnVelocityId') | ForEach-Object {
                            Remove-ItemProperty -Path "$appxShell\$shell" -Name $_ -ErrorAction SilentlyContinue
                        }
                    }
                }
                Set-Service -Name Spooler -StartupType Automatic -ErrorAction SilentlyContinue
                Set-Service -Name PrintWorkFlowUserSvc -StartupType Manual -ErrorAction SilentlyContinue
                foreach ($f in 'Printing-Foundation-Features','Printing-Foundation-InternetPrinting-Client','Printing-XPSServices-Features','Printing-PrintToPDFServices-Features') {
                    Start-Process -FilePath 'dism.exe' -ArgumentList '/Online','/Enable-Feature',"/FeatureName:$f",'/NoRestart' -WindowStyle Hidden -Wait
                }
                Start-Process -FilePath 'dism.exe' -ArgumentList '/Online','/Add-Capability','/CapabilityName:Print.Management.Console~~~~0.0.1.0','/NoRestart' -WindowStyle Hidden -Wait
            }
        }
    }

    SuperFetch = @{
        Group     = 'Advanced'
        Label       = 'SuperFetch（SysMain）'
        Description = '启用或禁用 SysMain 预读服务及磁盘预读过滤器。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $false
        Detect    = {
            $s = Get-Service -Name SysMain -ErrorAction SilentlyContinue
            if ($s -and $s.StartType -ne 'Disabled') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)

            $volKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{71a27cdd-812a-11d0-bec7-08002be2092f}'
            $filters = (Get-ItemProperty -Path $volKey -Name 'LowerFilters' -ErrorAction SilentlyContinue).LowerFilters

            if ($Mode -eq 'Disabled') {
                if ($filters) {
                    $new = @($filters | Where-Object { $_ -ne 'rdyboost' })
                    if ($new.Count -gt 0) { Set-AtlasRegistryValue -Path $volKey -Name 'LowerFilters' -Value $new -Type MultiString }
                    else { Remove-ItemProperty -Path $volKey -Name 'LowerFilters' -ErrorAction SilentlyContinue }
                }
                Set-AtlasRegistryValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\rdyboost' -Name 'Start' -Value 4 -Type DWord
                Remove-Item -Path 'Registry::HKEY_CLASSES_ROOT\Drive\shellex\PropertySheetHandlers\{55B3A0BD-4D28-42fe-8CFB-FA3EDFF969B8}' -Recurse -Force -ErrorAction SilentlyContinue
                Set-AtlasRegistryValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SysMain' -Name 'Start' -Value 4 -Type DWord
            }
            else {
                if ($filters -and ($filters -notcontains 'rdyboost')) {
                    Set-AtlasRegistryValue -Path $volKey -Name 'LowerFilters' -Value (@($filters) + 'rdyboost') -Type MultiString
                }
                elseif (-not $filters) {
                    Set-AtlasRegistryValue -Path $volKey -Name 'LowerFilters' -Value @('rdyboost') -Type MultiString
                }
                Set-AtlasRegistryValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\rdyboost' -Name 'Start' -Value 0 -Type DWord
                New-Item -Path 'Registry::HKEY_CLASSES_ROOT\Drive\shellex\PropertySheetHandlers\{55B3A0BD-4D28-42fe-8CFB-FA3EDFF969B8}' -Force -ErrorAction SilentlyContinue | Out-Null
                Set-AtlasRegistryValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\SysMain' -Name 'Start' -Value 2 -Type DWord
            }
        }
    }

}
