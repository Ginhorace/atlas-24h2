# Interface domain - settings that live under "4. Interface Tweaks".
# Returns one hashtable; the engine merges and validates it.

@{

    ModernVolumeFlyout = @{
        Group     = 'Interface'
        Label       = '现代音量浮窗'
        Description = '使用 Windows 11 现代音量控制浮窗，Old 恢复旧版。'
        Modes     = @('Modern', 'Old')
        Default   = 'Modern'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\MTCUVC' -Name 'EnableMtcUvc' -ErrorAction SilentlyContinue).EnableMtcUvc
            if ($null -eq $v) { 'Modern' } else { 'Old' }
        }
        Registry  = @{
            'Modern' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\MTCUVC'; Name = 'EnableMtcUvc'; Remove = $true }
            )
            'Old'    = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\MTCUVC'; Name = 'EnableMtcUvc'; Value = 0; Type = 'DWord' }
            )
        }
    }

    ModernBatteryFlyout = @{
        Group     = 'Interface'
        Label       = '现代电池浮窗'
        Description = '使用 Windows 11 现代电池与电源浮窗，Old 恢复旧版。'
        Modes     = @('Modern', 'Old')
        Default   = 'Modern'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell' -Name 'UseWin32BatteryFlyout' -ErrorAction SilentlyContinue).UseWin32BatteryFlyout
            if ($v -eq 1) { 'Old' } else { 'Modern' }
        }
        Registry  = @{
            'Modern' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell'; Name = 'UseWin32BatteryFlyout'; Value = 0; Type = 'DWord' }
            )
            'Old'    = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell'; Name = 'UseWin32BatteryFlyout'; Value = 1; Type = 'DWord' }
            )
        }
    }

    ModernDateTime = @{
        Group     = 'Interface'
        Label       = '现代日期时间浮窗'
        Description = '使用 Windows 11 现代日期时间与日历浮窗，Old 恢复旧版。'
        Modes     = @('Modern', 'Old')
        Default   = 'Modern'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell' -Name 'UseWin32TrayClockExperience' -ErrorAction SilentlyContinue).UseWin32TrayClockExperience
            if ($v -eq 1) { 'Old' } else { 'Modern' }
        }
        Registry  = @{
            'Modern' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell'; Name = 'UseWin32TrayClockExperience'; Value = 0; Type = 'DWord' }
            )
            'Old'    = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ImmersiveShell'; Name = 'UseWin32TrayClockExperience'; Value = 1; Type = 'DWord' }
            )
        }
    }

    ShortcutIcon = @{
        Group     = 'Interface'
        Label       = '快捷方式图标箭头'
        Description = '设置快捷方式箭头叠加图标：Windows 默认、经典或隐藏。'
        Modes     = @('WindowsDefault', 'Classic', 'None')
        Default   = 'WindowsDefault'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons' -Name '29' -ErrorAction SilentlyContinue).'29'
            if ($null -eq $v) { 'WindowsDefault' }
            elseif ("$v" -like '*Classic.ico*') { 'Classic' }
            elseif ("$v" -like '*Blank.ico*') { 'None' }
            else { $null }
        }
        Registry  = @{
            'WindowsDefault' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons'; Name = '29'; Remove = $true }
            )
            'Classic'        = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons'; Name = '29'; Value = 'C:\Windows\AtlasModules\Other\Classic.ico,0'; Type = 'String' }
            )
            'None'           = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Shell Icons'; Name = '29'; Value = 'C:\Windows\AtlasModules\Other\Blank.ico,0'; Type = 'String' }
            )
        }
    }

    LockScreen = @{
        Group     = 'Interface'
        Label       = '锁屏界面'
        Description = '显示或隐藏锁屏界面。'
        Modes     = @('Shown', 'Hidden')
        Default   = 'Shown'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization' -Name 'NoLockScreen' -ErrorAction SilentlyContinue).NoLockScreen
            if ($v -eq 1) { 'Hidden' } else { 'Shown' }
        }
        Registry  = @{
            'Shown'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization'; Name = 'NoLockScreen'; Remove = $true }
            )
            'Hidden' = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization'; Name = 'NoLockScreen'; Value = 1; Type = 'DWord' }
            )
        }
    }

    ExtractContextMenu = @{
        Group     = 'Interface'
        Label       = '全部解压缩右键菜单'
        Description = '移除或恢复资源管理器的全部解压缩上下文菜单项。'
        Modes     = @('Removed', 'Added')
        Default   = 'Removed'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked' -Name '{b8cdcb65-b1bf-4b42-9428-1dfdb7ee92af}' -ErrorAction SilentlyContinue).'{b8cdcb65-b1bf-4b42-9428-1dfdb7ee92af}'
            if ($null -eq $v) { 'Added' } else { 'Removed' }
        }
        Registry  = @{
            'Removed' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{b8cdcb65-b1bf-4b42-9428-1dfdb7ee92af}'; Value = ''; Type = 'String' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{BD472F60-27FA-11cf-B8B4-444553540000}'; Value = ''; Type = 'String' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{EE07CEF5-3441-4CFB-870A-4002C724783A}'; Value = ''; Type = 'String' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{D12E3394-DE4B-4777-93E9-DF0AC88F8584}'; Value = ''; Type = 'String' }
            )
            'Added'   = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{b8cdcb65-b1bf-4b42-9428-1dfdb7ee92af}'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{BD472F60-27FA-11cf-B8B4-444553540000}'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{EE07CEF5-3441-4CFB-870A-4002C724783A}'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{D12E3394-DE4B-4777-93E9-DF0AC88F8584}'; Remove = $true }
            )
        }
    }

    RunWithPriority = @{
        Group     = 'Interface'
        Label       = '以指定优先级运行右键菜单'
        Description = '移除或添加以高、低优先级运行程序的右键菜单。'
        Modes     = @('Removed', 'Added')
        Default   = 'Removed'
        AutoApply = $true
        Detect    = {
            if (Test-Path -LiteralPath 'Registry::HKEY_CLASSES_ROOT\exefile\Shell\Priority') { 'Added' } else { 'Removed' }
        }
        Apply     = {
            param([string] $Mode)

            $root = 'Registry::HKEY_CLASSES_ROOT\exefile\Shell\Priority'
            if ($Mode -eq 'Removed') {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
                return
            }

            $levels = @(
                @{ id = '001flyout'; label = 'Realtime'; cmd = 'powershell start -file ''cmd'' -args ''/c start """Realtime App""" /Realtime """%1"""'' -verb runas' },
                @{ id = '002flyout'; label = 'High'; cmd = 'cmd /c start "" /High "%1"' },
                @{ id = '003flyout'; label = 'Above normal'; cmd = 'cmd /c start "" /AboveNormal "%1"' },
                @{ id = '004flyout'; label = 'Normal'; cmd = 'cmd /c start "" /Normal "%1"' },
                @{ id = '005flyout'; label = 'Below normal'; cmd = 'cmd /c start "" /BelowNormal "%1"' },
                @{ id = '006flyout'; label = 'Low'; cmd = 'cmd /c start "" /Low "%1"' }
            )

            foreach ($level in $levels) {
                $key = "$root\shell\$($level.id)"
                New-Item -Path $key -Force | Out-Null
                Set-AtlasRegistryValue -Path $key -Value $level.label
                New-Item -Path "$key\command" -Force | Out-Null
                Set-AtlasRegistryValue -Path "$key\command" -Value $level.cmd
            }
        }
    }

    OldContextMenu = @{
        Group     = 'Interface'
        Label       = 'Windows 11 右键菜单样式'
        Description = 'Old 恢复经典 Windows 10 右键菜单，New 使用 Windows 11 新菜单。'
        Modes     = @('Old', 'New')
        Default   = 'Old'
        AutoApply = $true
        Detect    = {
            if (Test-Path -LiteralPath 'Registry::HKEY_CURRENT_USER\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}') { 'Old' } else { 'New' }
        }
        Apply     = {
            param([string] $Mode)
            $key = 'Registry::HKEY_CURRENT_USER\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}'
            if ($Mode -eq 'Old') {
                New-Item -Path "$key\InprocServer32" -Force | Out-Null
                Set-AtlasRegistryValue -Path "$key\InprocServer32" -Value ''
            } else {
                Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    EdgeSwipe = @{
        Group     = 'Interface'
        Label       = 'Edge 边缘滑动'
        Description = '允许或禁止触控板与屏幕边缘滑动打开操作中心等手势。'
        Modes     = @('Allowed', 'Disallowed')
        Default   = 'Allowed'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\Software\Policies\Microsoft\Windows\EdgeUI' -Name 'AllowEdgeSwipe' -ErrorAction SilentlyContinue).AllowEdgeSwipe
            if ($v -eq 0) { 'Disallowed' } else { 'Allowed' }
        }
        Registry  = @{
            'Allowed'    = @(
                @{ Path = 'HKLM:\Software\Policies\Microsoft\Windows\EdgeUI'; Name = 'AllowEdgeSwipe'; Remove = $true }
            )
            'Disallowed' = @(
                @{ Path = 'HKLM:\Software\Policies\Microsoft\Windows\EdgeUI'; Name = 'AllowEdgeSwipe'; Value = 0; Type = 'DWord' }
            )
        }
    }

    AppIconThumbnail = @{
        Group     = 'Interface'
        Label       = '任务栏缩略图应用图标'
        Description = '在任务栏窗口预览中显示或隐藏应用图标。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'ShowTypeOverlay' -ErrorAction SilentlyContinue).ShowTypeOverlay
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Enabled'  = @(
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowTypeOverlay'; Value = 1; Type = 'DWord' }
            )
            'Disabled' = @(
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowTypeOverlay'; Value = 0; Type = 'DWord' }
            )
        }
    }

    AutomaticFolderDiscovery = @{
        Group     = 'Interface'
        Label       = '自动文件夹类型发现'
        Description = '禁用后资源管理器不再自动探测文件夹内容类型以提升响应速度。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell' -Name 'FolderType' -ErrorAction SilentlyContinue).FolderType
            if ($v -eq 'NotSpecified') { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $bags = 'Registry::HKEY_CURRENT_USER\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags'
            if ($Mode -eq 'Disabled') {
                Remove-Item -LiteralPath $bags -Recurse -Force -ErrorAction SilentlyContinue
                New-Item -Path "$bags\AllFolders\Shell" -Force | Out-Null
                Set-AtlasRegistryValue -Path "$bags\AllFolders\Shell" -Name 'FolderType' -Value 'NotSpecified' -Type String
            } else {
                Remove-Item -LiteralPath "$bags\AllFolders" -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    CompactView = @{
        Group     = 'Interface'
        Label       = '紧凑视图'
        Description = '在文件资源管理器中启用或关闭紧凑显示间距。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'UseCompactMode' -ErrorAction SilentlyContinue).UseCompactMode
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Enabled'  = @(
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'UseCompactMode'; Value = 1; Type = 'DWord' }
            )
            'Disabled' = @(
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'UseCompactMode'; Value = 0; Type = 'DWord' }
            )
        }
    }

    Gallery = @{
        Group     = 'Interface'
        Label       = '资源管理器图库'
        Description = '在文件资源管理器左侧显示或隐藏图库。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}' -Name 'System.IsPinnedToNameSpaceTree' -ErrorAction SilentlyContinue).'System.IsPinnedToNameSpaceTree'
            if ($v -eq 1) { 'Enabled' } else { 'Disabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}'; Name = 'System.IsPinnedToNameSpaceTree'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}'; Name = 'System.IsPinnedToNameSpaceTree'; Value = 1; Type = 'DWord' }
            )
        }
    }

    QuickAccess = @{
        Group     = 'Interface'
        Label       = '快速访问'
        Description = '显示或移除文件资源管理器中的快速访问。'
        Modes     = @('Shown', 'Removed')
        Default   = 'Shown'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' -Name 'HubMode' -ErrorAction SilentlyContinue).HubMode
            if ($v -eq 1) { 'Removed' } else { 'Shown' }
        }
        Registry  = @{
            'Shown'   = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer'; Name = 'HubMode'; Remove = $true }
            )
            'Removed' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer'; Name = 'HubMode'; Value = 1; Type = 'DWord' }
            )
        }
    }

    RemovableDrivesInSidebar = @{
        Group     = 'Interface'
        Label       = '侧边栏显示可移动驱动器'
        Description = '启用时在资源管理器左侧显示可移动驱动器，禁用时隐藏。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            if (Test-Path -LiteralPath 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\DelegateFolders\{F5FB2C77-0E2F-4A16-A381-3E560C68BC83}') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            $keys = @(
                'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\DelegateFolders\{F5FB2C77-0E2F-4A16-A381-3E560C68BC83}',
                'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace\DelegateFolders\{F5FB2C77-0E2F-4A16-A381-3E560C68BC83}\{F5FB2C77-0E2F-4A16-A381-3E560C68BC83}'
            )
            foreach ($key in $keys) {
                if ($Mode -eq 'Enabled') {
                    New-Item -Path $key -Force | Out-Null
                    Set-AtlasRegistryValue -Path $key -Value 'Removable Drives'
                } else {
                    Remove-Item -LiteralPath $key -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
        }
    }

    ShortcutText = @{
        Group     = 'Interface'
        Label       = '快捷方式名称后缀'
        Description = '禁用时移除快捷方式名称中的「- 快捷方式」后缀。'
        Modes     = @('Disabled', 'Restored')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates' -Name 'ShortcutNameTemplate' -ErrorAction SilentlyContinue).ShortcutNameTemplate
            if ($null -eq $v) { 'Restored' } else { 'Disabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates'; Name = 'ShortcutNameTemplate'; Value = '%s.lnk'; Type = 'String' }
            )
            'Restored' = @(
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\NamingTemplates'; Name = 'ShortcutNameTemplate'; Remove = $true }
            )
        }
    }

    SnapLayouts = @{
        Group     = 'Interface'
        Label       = '贴靠布局'
        Description = '启用或禁用 Windows 11 窗口贴靠布局与贴靠栏。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' -Name 'EnableSnapAssistFlyout' -ErrorAction SilentlyContinue).EnableSnapAssistFlyout
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Enabled'  = @(
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'EnableSnapAssistFlyout'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'EnableSnapBar'; Value = 1; Type = 'DWord' }
            )
            'Disabled' = @(
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'EnableSnapAssistFlyout'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'EnableSnapBar'; Value = 0; Type = 'DWord' }
            )
        }
    }

    VerboseMessages = @{
        Group     = 'Interface'
        Label       = '详细状态消息'
        Description = '在开机、关机与登录时显示详细状态信息。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'verbosestatus' -ErrorAction SilentlyContinue).verbosestatus
            if ($v -eq 1) { 'Enabled' } else { 'Disabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'verbosestatus'; Remove = $true }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'; Name = 'verbosestatus'; Value = 1; Type = 'DWord' }
            )
        }
    }

    RecentItems = @{
        Group     = 'Interface'
        Label       = '最近使用的项目'
        Description = '禁用时关闭最近文档记录、最常用列表与相关隐私追踪；启用时恢复。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer' -Name 'NoRecentDocsHistory' -ErrorAction SilentlyContinue).NoRecentDocsHistory
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)

            $hkcuExplorer = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
            $hkcuPolExpl  = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer'
            $hklmExplorer = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer'
            $hklmPolExpl  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'
            $advanced     = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'

            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path $hkcuExplorer -Name 'NoInstrumentation' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hkcuExplorer -Name 'ClearRecentDocsOnExit' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hkcuExplorer -Name 'NoRecentDocsHistory' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hkcuPolExpl -Name 'NoRemoteDestinations' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hklmExplorer -Name 'NoStartMenuMFUprogramsList' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hklmExplorer -Name 'NoRecentDocsHistory' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hklmPolExpl -Name 'ShowOrHideMostUsedApps' -Value 2 -Type DWord
                Set-AtlasRegistryValue -Path $hklmPolExpl -Name 'HideRecentlyAddedApps' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $advanced -Name 'Start_TrackProgs' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $advanced -Name 'Start_TrackDocs' -Value 0 -Type DWord
            } else {
                @('NoInstrumentation', 'ClearRecentDocsOnExit', 'NoRecentDocsHistory') | ForEach-Object {
                    Remove-ItemProperty -Path $hkcuExplorer -Name $_ -ErrorAction SilentlyContinue
                }
                Remove-ItemProperty -Path $hkcuPolExpl -Name 'NoRemoteDestinations' -ErrorAction SilentlyContinue
                @('NoStartMenuMFUprogramsList', 'NoRecentDocsHistory') | ForEach-Object {
                    Remove-ItemProperty -Path $hklmExplorer -Name $_ -ErrorAction SilentlyContinue
                }
                @('ShowOrHideMostUsedApps', 'HideRecentlyAddedApps') | ForEach-Object {
                    Remove-ItemProperty -Path $hklmPolExpl -Name $_ -ErrorAction SilentlyContinue
                }
                Set-AtlasRegistryValue -Path $advanced -Name 'Start_TrackProgs' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $advanced -Name 'Start_TrackDocs' -Value 1 -Type DWord
            }
        }
    }

    StartMenu = @{
        Group     = 'Interface'
        Label       = '开始菜单布局'
        Description = '精简开始菜单：清空固定列表、隐藏推荐区与最常用列表；启用时恢复默认。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer' -Name 'HideRecommendedSection' -ErrorAction SilentlyContinue).HideRecommendedSection
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start'; Name = 'ConfigureStartPins'; Value = '{"pinnedList":[]}'; Type = 'String' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'; Name = 'HideRecommendedSection'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start'; Name = 'HideRecommendedSection'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Education'; Name = 'IsEducationEnvironment'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'; Name = 'HideRecommendedPersonalizedSites'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_IrisRecommendations'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_AccountNotifications'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_Layout'; Value = 1; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start'; Name = 'ConfigureStartPins'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'; Name = 'HideRecommendedSection'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start'; Name = 'HideRecommendedSection'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Education'; Name = 'IsEducationEnvironment'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer'; Name = 'HideRecommendedPersonalizedSites'; Remove = $true }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_IrisRecommendations'; Remove = $true }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_AccountNotifications'; Remove = $true }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'Start_Layout'; Remove = $true }
            )
        }
    }

    VisualEffects = @{
        Group     = 'Interface'
        Label       = '视觉特效'
        Description = 'Atlas 精简动画特效以提升性能，WindowsDefault 使用系统默认视觉效果。'
        Modes     = @('Atlas', 'WindowsDefault')
        Default   = 'Atlas'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' -Name 'VisualFXSetting' -ErrorAction SilentlyContinue).VisualFXSetting
            if ($v -eq 3) { 'Atlas' } else { 'WindowsDefault' }
        }
        Apply     = {
            param([string] $Mode)

            $desktop  = 'HKCU:\Control Panel\Desktop'
            $wm       = 'HKCU:\Control Panel\Desktop\WindowMetrics'
            $adv      = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
            $vf       = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
            $dwm      = 'HKCU:\SOFTWARE\Microsoft\Windows\DWM'

            if ($Mode -eq 'Atlas') {
                Set-AtlasRegistryValue -Path $desktop -Name 'FontSmoothing' -Value '2' -Type String
                Set-AtlasRegistryValue -Path $desktop -Name 'UserPreferencesMask' -Value ([byte[]](0x90,0x12,0x03,0x80,0x10,0x00,0x00,0x00)) -Type Binary
                Set-AtlasRegistryValue -Path $desktop -Name 'DragFullWindows' -Value '1' -Type String
                Set-AtlasRegistryValue -Path $wm -Name 'MinAnimate' -Value '0' -Type String
                Set-AtlasRegistryValue -Path $adv -Name 'ListviewAlphaSelect' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $adv -Name 'IconsOnly' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $adv -Name 'TaskbarAnimations' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $adv -Name 'ListviewShadow' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $vf -Name 'VisualFXSetting' -Value 3 -Type DWord
                Set-AtlasRegistryValue -Path $dwm -Name 'EnableAeroPeek' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $dwm -Name 'AlwaysHibernateThumbnails' -Value 0 -Type DWord
            } else {
                Set-AtlasRegistryValue -Path $desktop -Name 'FontSmoothing' -Value '2' -Type String
                Set-AtlasRegistryValue -Path $desktop -Name 'UserPreferencesMask' -Value ([byte[]](0x9E,0x1E,0x07,0x80,0x12,0x00,0x00,0x00)) -Type Binary
                Set-AtlasRegistryValue -Path $desktop -Name 'DragFullWindows' -Value '1' -Type String
                Set-AtlasRegistryValue -Path $wm -Name 'MinAnimate' -Value '1' -Type String
                Set-AtlasRegistryValue -Path $adv -Name 'ListviewAlphaSelect' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $adv -Name 'IconsOnly' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $adv -Name 'TaskbarAnimations' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $adv -Name 'ListviewShadow' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $vf -Name 'VisualFXSetting' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $dwm -Name 'EnableAeroPeek' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $dwm -Name 'AlwaysHibernateThumbnails' -Value 1 -Type DWord
            }
        }
    }

}
