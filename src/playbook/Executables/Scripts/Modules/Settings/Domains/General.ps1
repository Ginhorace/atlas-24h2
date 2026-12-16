# General domain - settings that live under "3. General Configuration".
# Returns one hashtable; the engine merges and validates it.

@{

    Copilot = @{
        Group     = 'General'
        Label       = 'Copilot（任务栏按钮与策略）'
        Description = '关闭 Copilot 并隐藏任务栏按钮；安装期是否写入由「禁用 Windows AI 功能」选项决定。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        # Install-time writes are gated by the windows-ai-disable option in tweaks/qol.yml
        AutoApply = $false
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -Name 'TurnOffWindowsCopilot' -ErrorAction SilentlyContinue).TurnOffWindowsCopilot
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Name = 'ShowCopilotButton'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot'; Name = 'TurnOffWindowsCopilot'; Value = 1; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot'; Name = 'TurnOffWindowsCopilot'; Remove = $true }
            )
        }
    }

    Recall = @{
        Group     = 'General'
        Label       = 'Recall（回顾）'
        Description = '关闭 Windows Recall 的数据分析与快照策略；安装期随「禁用 Windows AI 功能」选项执行。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        # Install-time writes are gated by the windows-ai-disable option in tweaks/privacy.yml
        AutoApply = $false
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI' -Name 'DisableAIDataAnalysis' -ErrorAction SilentlyContinue).DisableAIDataAnalysis
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableAIDataAnalysis'; Value = 1; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Name = 'DisableAIDataAnalysis'; Remove = $true }
            )
        }
    }

    AutomaticUpdates = @{
        Group     = 'General'
        Label       = 'Windows 自动更新'
        Description = '禁用时停止自动下载与安装更新并排除驱动；启用时恢复 Windows 默认自动更新。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $false
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU' -Name 'NoAutoUpdate' -ErrorAction SilentlyContinue).NoAutoUpdate
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'AUOptions'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAutoUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAUAsDefaultShutdownOption'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'; Name = 'HideMCTLink'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ManagePreviewBuilds'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ManagePreviewBuildsPolicyValue'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds'; Name = 'AllowBuildPreview'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds'; Name = 'EnableConfigFlighting'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds'; Name = 'EnableExperimentation'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsSelfHost\UI\Visibility'; Name = 'HideInsiderPage'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Update'; Name = 'ExcludeWUDriversInQualityUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Update'; Name = 'ExcludeWUDriversInQualityUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'; Name = 'ExcludeWUDriversInQualityUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ExcludeWUDriversInQualityUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Update\ExcludeWUDriversInQualityUpdate'; Name = 'value'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata'; Name = 'PreventDeviceMetadataFromNetwork'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching'; Name = 'SearchOrderConfig'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching'; Name = 'DontSearchWindowsUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\DevHomeUpdate'; Name = 'workCompleted'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\OutlookUpdate'; Name = 'workCompleted'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'AUPowerManagement'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAutoRebootWithLoggedOnUsers'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer'; Name = 'DisableCoInstallers'; Remove = $true }
            )
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAutoUpdate'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAUAsDefaultShutdownOption'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'; Name = 'HideMCTLink'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ManagePreviewBuilds'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ManagePreviewBuildsPolicyValue'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds'; Name = 'AllowBuildPreview'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds'; Name = 'EnableConfigFlighting'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds'; Name = 'EnableExperimentation'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsSelfHost\UI\Visibility'; Name = 'HideInsiderPage'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Update'; Name = 'ExcludeWUDriversInQualityUpdate'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Update'; Name = 'ExcludeWUDriversInQualityUpdate'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'; Name = 'ExcludeWUDriversInQualityUpdate'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'ExcludeWUDriversInQualityUpdate'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\Update\ExcludeWUDriversInQualityUpdate'; Name = 'value'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata'; Name = 'PreventDeviceMetadataFromNetwork'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching'; Name = 'SearchOrderConfig'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching'; Name = 'DontSearchWindowsUpdate'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\DevHomeUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\DevHomeUpdate'; Name = 'workCompleted'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\OutlookUpdate'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Orchestrator\UScheduler\OutlookUpdate'; Name = 'workCompleted'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Name = 'AUPowerManagement'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Name = 'NoAutoRebootWithLoggedOnUsers'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Installer'; Name = 'DisableCoInstallers'; Value = 1; Type = 'DWord' }
            )
        }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Enabled') {
                foreach ($key in 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\DevHomeUpdate','HKLM:\SOFTWARE\Microsoft\WindowsUpdate\Orchestrator\UScheduler_Oobe\OutlookUpdate') {
                    if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
                }
            }
        }
    }

    BackgroundApps = @{
        Group     = 'General'
        Label       = '后台应用'
        Description = '禁止后台应用在后台运行以节省资源。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications' -Name 'GlobalUserDisabled' -ErrorAction SilentlyContinue).GlobalUserDisabled
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications'; Name = 'GlobalUserDisabled'; Value = 1; Type = 'DWord' }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search'; Name = 'BackgroundAppGlobalToggle'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications'; Name = 'GlobalUserDisabled'; Remove = $true }
                @{ Path = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search'; Name = 'BackgroundAppGlobalToggle'; Remove = $true }
            )
        }
    }

    CpuIdle = @{
        Group     = 'General'
        Label       = 'CPU 空闲节能'
        Description = '启用或关闭处理器空闲时的节能状态。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $out = powercfg /query SCHEME_CURRENT SUB_PROCESSOR 5d76a2ca-e8c0-402f-a133-2158492d58ad 2>$null
            if ($out -match 'AC.*Index.*0x0+1\b') { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $value = if ($Mode -eq 'Disabled') { '1' } else { '0' }
            Start-Process -FilePath 'powercfg.exe' -ArgumentList '/setacvalueindex','scheme_current','sub_processor','5d76a2ca-e8c0-402f-a133-2158492d58ad',$value -WindowStyle Hidden -Wait
            Start-Process -FilePath 'powercfg.exe' -ArgumentList '/setactive','scheme_current' -WindowStyle Hidden -Wait
        }
    }

    CpuIdleContextMenu = @{
        Group     = 'General'
        Label       = '桌面 CPU 空闲开关'
        Description = '在桌面右键菜单添加或移除 CPU 空闲开关入口。'
        Modes     = @('Removed', 'Added')
        Default   = 'Removed'
        AutoApply = $true
        Detect    = {
            if (Test-Path -LiteralPath 'Registry::HKEY_CLASSES_ROOT\DesktopBackground\Shell\CpuIdle') { 'Added' } else { 'Removed' }
        }
        Apply     = {
            param([string] $Mode)

            $root = 'Registry::HKEY_CLASSES_ROOT\DesktopBackground\Shell\CpuIdle'
            if ($Mode -eq 'Removed') {
                Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
                return
            }

            $entry = Join-Path $env:windir 'AtlasModules\Scripts\AtlasSettings.ps1'
            New-Item -Path $root -Force | Out-Null
            Set-AtlasRegistryValue -Path $root -Name 'Icon' -Value 'powercpl.dll'
            Set-AtlasRegistryValue -Path $root -Name 'SubCommands' -Value ''
            Set-AtlasRegistryValue -Path $root -Name 'Position' -Value 'Bottom'
            Set-AtlasRegistryValue -Path $root -Name 'MUIVerb' -Value 'CPU Idle'

            foreach ($target in @(@('Disable Idle', 'Disabled'), @('Enable Idle', 'Enabled'))) {
                $key = "$root\Shell\$($target[0])"
                New-Item -Path $key -Force | Out-Null
                Set-AtlasRegistryValue -Path $key -Name 'MUIVerb' -Value $target[0]
                Set-AtlasRegistryValue -Path $key -Name 'Icon' -Value 'powercpl.dll'
                New-Item -Path "$key\Command" -Force | Out-Null
                Set-AtlasRegistryValue -Path "$key\Command" -Value "powershell -NoProfile -ExecutionPolicy Bypass -File `"$entry`" -Name CpuIdle -Mode $($target[1])"
            }
        }
    }

    DeliveryOptimization = @{
        Group     = 'General'
        Label       = '传递优化（P2P 更新分发）'
        Description = '禁用时关闭 Windows 更新的 P2P 传递优化下载。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -Name 'DODownloadMode' -ErrorAction SilentlyContinue).DODownloadMode
            if ($null -eq $v) { 'Enabled' } else { 'Disabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Name = 'DODownloadMode'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Name = 'DODownloadMode'; Remove = $true }
            )
        }
    }

    EdgeBloat = @{
        Group     = 'General'
        Label       = 'Edge 推广精简'
        Description = '关闭 Edge 的推广、推荐、购物助手与侧边栏等策略；默认已精简。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name 'HubsSidebarEnabled' -ErrorAction SilentlyContinue).HubsSidebarEnabled
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $edge = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
            $edgeUpd = 'HKLM:\SOFTWARE\Policies\Microsoft\EdgeUpdate'
            $values = @(
                'PersonalizationReportingEnabled','ShowRecommendationsEnabled','HideFirstRunExperience','UserFeedbackAllowed',
                'AlternateErrorPagesEnabled','EdgeCollectionsEnabled','EdgeShoppingAssistantEnabled','MicrosoftEdgeInsiderPromotionEnabled',
                'ShowMicrosoftRewards','WebWidgetAllowed','HubsSidebarEnabled','DiagnosticData','EdgeAssetDeliveryServiceEnabled',
                'ComposeInlineEnabled','WalletDonationEnabled','DefaultBrowserSettingsCampaignEnabled','ShowDownloadsInsecureWarningsEnabled'
            )
            foreach ($name in $values) {
                if ($Mode -eq 'Disabled') {
                    if ($name -eq 'HideFirstRunExperience') { Set-AtlasRegistryValue -Path $edge -Name $name -Value 1 -Type DWord }
                    else { Set-AtlasRegistryValue -Path $edge -Name $name -Value 0 -Type DWord }
                } else {
                    Remove-ItemProperty -Path $edge -Name $name -ErrorAction SilentlyContinue
                }
            }
            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path $edgeUpd -Name 'CreateDesktopShortcutDefault' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path 'HKCU:\SOFTWARE\Policies\Microsoft\Edge' -Name 'HubsSidebarEnabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path "$edge\ExtensionInstallBlocklist" -Name '1' -Value 'ofefcgjbeghpigppfmkologfjadafddi' -Type String
            } else {
                Remove-ItemProperty -Path $edgeUpd -Name 'CreateDesktopShortcutDefault' -ErrorAction SilentlyContinue
                Remove-ItemProperty -Path 'HKCU:\SOFTWARE\Policies\Microsoft\Edge' -Name 'HubsSidebarEnabled' -ErrorAction SilentlyContinue
                Remove-ItemProperty -Path "$edge\ExtensionInstallBlocklist" -Name '1' -ErrorAction SilentlyContinue
            }
        }
    }

    EdgeAI = @{
        Group     = 'General'
        Label       = 'Edge AI 功能'
        Description = '关闭 Edge 内置 AI 策略（Copilot 上下文、AI API、AI 历史搜索、AI 主题等）。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name 'CopilotCDPPageContext' -ErrorAction SilentlyContinue).CopilotCDPPageContext
            if ($null -eq $v) { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            $values = [ordered]@{
                'CopilotCDPPageContext'                        = 0
                'CopilotPageContext'                           = 0
                'EdgeEntraCopilotPageContext'                  = 0
                'Microsoft365CopilotChatIconEnabled'           = 0
                'EdgeHistoryAISearchEnabled'                   = 0
                'GenAILocalFoundationalModelSettings'          = 1
                'BuiltInAIAPIsEnabled'                         = 0
                'AIGenThemesEnabled'                           = 0
                'DevToolsGenAiSettings'                        = 2
                'ShareBrowsingHistoryWithCopilotSearchAllowed' = 0
            }
            foreach ($root in 'HKLM:\SOFTWARE\Policies\Microsoft\Edge','HKCU:\SOFTWARE\Policies\Microsoft\Edge') {
                if ($Mode -eq 'Disabled') {
                    if (-not (Test-Path -LiteralPath $root)) { New-Item -Path $root -Force | Out-Null }
                    foreach ($name in $values.Keys) {
                        Set-AtlasRegistryValue -Path $root -Name $name -Value $values[$name] -Type DWord
                    }
                } elseif (Test-Path -LiteralPath $root) {
                    foreach ($name in $values.Keys) {
                        Remove-ItemProperty -Path $root -Name $name -ErrorAction SilentlyContinue
                    }
                }
            }
        }
    }

    FileSharing = @{
        Group     = 'General'
        Label       = '文件共享（SMB 服务器）'
        Description = '启用或禁用 SMB 文件共享相关服务与设置。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $false
        Detect    = {
            $s = Get-Service -Name LanmanServer -ErrorAction SilentlyContinue
            if ($s -and $s.StartType -ne 'Disabled') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            $script = if ($Mode -eq 'Enabled') { 'Enable_File_Sharing.ps1' } else { 'Disable_File_Sharing.ps1' }
            $path = Join-Path $env:windir "AtlasModules\Scripts\ScriptWrappers\$script"
            & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $path
        }
    }

    GiveAccessToMenu = @{
        Group     = 'General'
        Label       = '授予访问权限右键菜单'
        Description = '移除或恢复文件与文件夹上的共享访问右键菜单。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            if (Test-Path -LiteralPath 'Registry::HKEY_CLASSES_ROOT\*\shellex\ContextMenuHandlers\Sharing') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            $keys = @('*\shellex\ContextMenuHandlers\Sharing','Directory\Background\shellex\ContextMenuHandlers\Sharing',
                'Directory\shellex\ContextMenuHandlers\Sharing','Drive\shellex\ContextMenuHandlers\Sharing',
                'LibraryFolder\background\shellex\ContextMenuHandlers\Sharing','UserLibraryFolder\shellex\ContextMenuHandlers\Sharing')
            foreach ($k in $keys) {
                $path = "Registry::HKEY_CLASSES_ROOT\$k"
                if ($Mode -eq 'Enabled') {
                    New-Item -Path $path -Force | Out-Null
                    Set-AtlasRegistryValue -Path $path -Value '{f81e9010-6ea4-11ce-a7ff-00aa003ca9f6}'
                } else {
                    Remove-Item -LiteralPath $path -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
        }
    }

    NetworkNavigationPane = @{
        Group     = 'General'
        Label       = '资源管理器网络导航窗格'
        Description = '隐藏或显示文件资源管理器左侧的网络节点。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Classes\CLSID\{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}' -Name 'System.IsPinnedToNameSpaceTree' -ErrorAction SilentlyContinue).'System.IsPinnedToNameSpaceTree'
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKCU:\SOFTWARE\Classes\CLSID\{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}'; Name = 'System.IsPinnedToNameSpaceTree'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKCU:\SOFTWARE\Classes\CLSID\{F02C1A0D-BE21-4350-88B0-7367FC96EF3C}'; Name = 'System.IsPinnedToNameSpaceTree'; Remove = $true }
            )
        }
    }

    FsoGameBar = @{
        Group     = 'General'
        Label       = 'FSO 与游戏栏'
        Description = '配置全屏优化与 Xbox Game Bar 录制相关项。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\System\GameConfigStore' -Name 'GameDVR_Enabled' -ErrorAction SilentlyContinue).GameDVR_Enabled
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $gc = 'HKCU:\System\GameConfigStore'
            $gb = 'HKCU:\System\GameBar'
            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_DSEBehavior' -Value 2 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_DXGIHonorFSEWindowsCompatible' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_EFSEFeatureFlags' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_FSEBehavior' -Value 2 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_FSEBehaviorMode' -Value 2 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_HonorUserFSEBehaviorMode' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -Name '__COMPAT_LAYER' -Value '~ DISABLEDXMAXIMIZEDWINDOWEDMODE' -Type String
                Set-AtlasRegistryValue -Path $gb -Name 'GamePanelStartupTipIndex' -Value 3 -Type DWord
                Set-AtlasRegistryValue -Path $gb -Name 'ShowStartupPanel' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $gb -Name 'UseNexusForGameBarEnabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter' -Name 'ActivationType' -Value 0 -Type DWord -ErrorAction SilentlyContinue
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\GameDVR' -Name 'AllowGameDVR' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR' -Name 'value' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_Enabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -Value 0 -Type DWord
            } else {
                @('GameDVR_DSEBehavior','GameDVR_FSEBehavior') | ForEach-Object { Remove-ItemProperty -Path $gc -Name $_ -ErrorAction SilentlyContinue }
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_DXGIHonorFSEWindowsCompatible' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_EFSEFeatureFlags' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_FSEBehaviorMode' -Value 2 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_HonorUserFSEBehaviorMode' -Value 0 -Type DWord
                Remove-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment' -Name '__COMPAT_LAYER' -ErrorAction SilentlyContinue
                @('GamePanelStartupTipIndex','ShowStartupPanel','UseNexusForGameBarEnabled') | ForEach-Object { Remove-ItemProperty -Path $gb -Name $_ -ErrorAction SilentlyContinue }
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\WindowsRuntime\ActivatableClassId\Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter' -Name 'ActivationType' -Value 1 -Type DWord -ErrorAction SilentlyContinue
                Remove-Item -LiteralPath 'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Windows\GameDVR' -Recurse -Force -ErrorAction SilentlyContinue
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\PolicyManager\default\ApplicationManagement\AllowGameDVR' -Name 'value' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $gc -Name 'GameDVR_Enabled' -Value 1 -Type DWord
                Remove-ItemProperty -Path 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR' -Name 'AppCaptureEnabled' -ErrorAction SilentlyContinue
            }
        }
    }

    Hibernation = @{
        Group     = 'General'
        Label       = '休眠'
        Description = '禁用时执行 powercfg /h off 并移除电源菜单休眠项；安装默认禁用，面板可恢复。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FlyoutMenuSettings' -Name 'ShowHibernateOption' -ErrorAction SilentlyContinue).ShowHibernateOption
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $on = if ($Mode -eq 'Enabled') { 'on' } else { 'off' }
            $val = if ($Mode -eq 'Enabled') { 1 } else { 0 }
            Start-Process -FilePath 'powercfg.exe' -ArgumentList '/h', $on -WindowStyle Hidden -Wait
            Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FlyoutMenuSettings' -Name 'ShowHibernateOption' -Value $val -Type DWord
        }
    }

    Location = @{
        Group     = 'General'
        Label       = '定位服务'
        Description = '禁用 Windows 定位服务及相关后台服务。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $s = Get-Service -Name lfsvc -ErrorAction SilentlyContinue
            if ($s -and $s.StartType -ne 'Disabled') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            if ($Mode -eq 'Disabled') {
                Set-Service -Name lfsvc -StartupType Disabled -ErrorAction SilentlyContinue
                Set-Service -Name MapsBroker -StartupType Disabled -ErrorAction SilentlyContinue
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice' -Name 'AllowFindMyDevice' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice' -Name 'LocationSyncEnabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location' -Name 'ShowGlobalPrompts' -Value 0 -Type DWord
            } else {
                Set-Service -Name lfsvc -StartupType Manual -ErrorAction SilentlyContinue
                Set-Service -Name MapsBroker -StartupType Automatic -ErrorAction SilentlyContinue
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice' -Name 'AllowFindMyDevice' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice' -Name 'LocationSyncEnabled' -Value 0 -Type DWord
            }
        }
    }

    PhoneLink = @{
        Group     = 'General'
        Label       = '手机连接（Phone Link）'
        Description = '禁用 Phone Link 相关策略与账户连接限制；安装默认禁用，取消选项时启用。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name 'NoConnectedUser' -ErrorAction SilentlyContinue).NoConnectedUser
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $sys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path $sys -Name 'NoConnectedUser' -Value 1 -Type DWord
            } else {
                Remove-ItemProperty -Path $sys -Name 'NoConnectedUser' -ErrorAction SilentlyContinue
            }
        }
    }

    PowerSaving = @{
        Group     = 'General'
        Label       = '节能设置'
        Description = '禁用时关闭节能特性并套用性能优先的电源策略；默认保持 Windows 节能行为。'
        Modes     = @('Default', 'Disabled')
        Default   = 'Default'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -Name 'HiberbootEnabled' -ErrorAction SilentlyContinue).HiberbootEnabled
            if ($v -eq 0) { 'Disabled' } else { 'Default' }
        }
        Apply     = {
            param([string] $Mode)
            $script = if ($Mode -eq 'Disabled') { 'Disable_Power_Saving.ps1' } else { 'Default_Power_Saving.ps1' }
            $path = Join-Path $env:windir "AtlasModules\Scripts\ScriptWrappers\$script"
            & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $path
        }
    }

    SearchIndexing = @{
        Group     = 'General'
        Label       = 'Windows 搜索索引'
        Description = '禁用时停用 WSearch 服务并隐藏索引设置页；完整模式恢复服务与设置页。'
        Modes     = @('Full', 'Minimal', 'Disabled')
        Default   = 'Minimal'
        AutoApply = $false
        Detect    = {
            $s = Get-Service -Name WSearch -ErrorAction SilentlyContinue
            $v = (Get-ItemProperty -Path 'HKLM:\Software\Microsoft\Windows Search\Gather\Windows\SystemIndex' -Name 'RespectPowerModes' -ErrorAction SilentlyContinue).RespectPowerModes
            if ($s -and $s.StartType -eq 'Disabled') { 'Disabled' }
            elseif ($v -eq 1) { 'Minimal' }
            else { 'Full' }
        }
        Apply     = {
            param([string] $Mode)
            $settingsPages = Join-Path $env:windir 'AtlasModules\Scripts\Settings_Pages.cmd'
            $page = 'cortana-windowssearch'

            if ($Mode -eq 'Disabled') {
                Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "call `"$settingsPages`" /hide $page /silent" -WindowStyle Hidden -Wait
                Get-CimInstance -ClassName Win32_Process -ErrorAction SilentlyContinue |
                    Where-Object { $_.CommandLine -match 'srchadmin\.dll' } |
                    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
                Set-Service -Name WSearch -StartupType Disabled -ErrorAction SilentlyContinue
                Stop-Service -Name WSearch -Force -ErrorAction SilentlyContinue
            } else {
                Start-Process -FilePath 'sc.exe' -ArgumentList 'config', 'WSearch', 'start=', 'delayed-auto' -WindowStyle Hidden -Wait
                Start-Service -Name WSearch -ErrorAction SilentlyContinue
                Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "call `"$settingsPages`" /unhide $page /silent" -WindowStyle Hidden -Wait
                Start-Process -FilePath 'gpupdate.exe' -WindowStyle Hidden -Wait
                if ($Mode -eq 'Minimal') {
                    Set-AtlasRegistryValue -Path 'HKLM:\Software\Microsoft\Windows Search\Gather\Windows\SystemIndex' -Name 'RespectPowerModes' -Value 1 -Type DWord
                } else {
                    Remove-ItemProperty -Path 'HKLM:\Software\Microsoft\Windows Search\Gather\Windows\SystemIndex' -Name 'RespectPowerModes' -ErrorAction SilentlyContinue
                }
                Set-AtlasRegistryValue -Path 'HKLM:\SOFTWARE\Microsoft\Windows Search' -Name 'SetupCompletedSuccessfully' -Value 0 -Type DWord
            }
        }
    }

    Sleep = @{
        Group     = 'General'
        Label       = '睡眠'
        Description = '启用或禁用系统睡眠及相应电源计划超时设置。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $out = powercfg /query SCHEME_CURRENT SUB_SLEEP 25dfa149-5dd1-4736-b5ab-e8a37b5b8187 2>$null
            if ($out -match 'AC.*Index.*0x0+0\b') { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $a = if ($Mode -eq 'Enabled') { '1' } else { '0' }
            $b = if ($Mode -eq 'Enabled') { '120' } else { '0' }
            $subs = @(
                @('238c9fa8-0aad-41ed-83f4-97be242c8f20','25dfa149-5dd1-4736-b5ab-e8a37b5b8187',$a),
                @('238c9fa8-0aad-41ed-83f4-97be242c8f20','abfc2519-3608-4c2a-94ea-171b0ed546ab',$a),
                @('238c9fa8-0aad-41ed-83f4-97be242c8f20','94ac6d29-73ce-41a6-809f-6363ba21b47e',$a),
                @('238c9fa8-0aad-41ed-83f4-97be242c8f20','7bc4a2f9-d8fc-4469-b07b-33eb785aaca0',$b),
                @('238c9fa8-0aad-41ed-83f4-97be242c8f20','bd3b718a-0680-4d9d-8ab2-e1d2b4ac806d',$a),
                @('2e601130-5351-4d9d-8e04-252966bad054','d502f7ee-1dc7-4efd-a55d-f04b6f5c0545',$a)
            )
            foreach ($s in $subs) {
                Start-Process -FilePath 'powercfg.exe' -ArgumentList '/setacvalueindex','scheme_current',$s[0],$s[1],$s[2] -WindowStyle Hidden -Wait
            }
            Start-Process -FilePath 'powercfg.exe' -ArgumentList '/setactive','scheme_current' -WindowStyle Hidden -Wait
        }
    }

    SleepStudy = @{
        Group     = 'General'
        Label       = '睡眠研究（SleepStudy）'
        Description = '禁用时关闭睡眠研究诊断日志并禁用 AnalyzeSystem 计划任务。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $s = Get-ScheduledTask -TaskName 'AnalyzeSystem' -TaskPath '\Microsoft\Windows\Power Efficiency Diagnostics\' -ErrorAction SilentlyContinue
            if ($s -and $s.State -eq 'Ready') { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            $op = if ($Mode -eq 'Disabled') { '/disable' } else { '/enable' }
            $logState = if ($Mode -eq 'Disabled') { '/e:false' } else { '/e:true' }
            Start-Process -FilePath 'schtasks.exe' -ArgumentList '/change','/tn','"Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem"',$op -WindowStyle Hidden -Wait
            foreach ($log in 'Microsoft-Windows-SleepStudy/Diagnostic','Microsoft-Windows-Kernel-Processor-Power/Diagnostic','Microsoft-Windows-UserModePowerService/Diagnostic') {
                Start-Process -FilePath 'wevtutil.exe' -ArgumentList 'set-log',"`"$log`"",$logState -WindowStyle Hidden -Wait
            }
        }
    }

    StoreAppArchiving = @{
        Group     = 'General'
        Label       = 'Microsoft Store 应用归档'
        Description = '禁用 Store 应用自动归档以节省空间的行为。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\Software\Policies\Microsoft\Windows\Appx' -Name 'AllowAutomaticAppArchiving' -ErrorAction SilentlyContinue).AllowAutomaticAppArchiving
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\Software\Policies\Microsoft\Windows\Appx'; Name = 'AllowAutomaticAppArchiving'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\Software\Policies\Microsoft\Windows\Appx'; Name = 'AllowAutomaticAppArchiving'; Value = 1; Type = 'DWord' }
            )
        }
    }

    SystemRestore = @{
        Group     = 'General'
        Label       = '系统还原'
        Description = '启用时保持系统还原可用（移除禁用策略）；禁用时关闭系统保护。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore' -Name 'DisableSR' -ErrorAction SilentlyContinue).DisableSR
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore'; Name = 'DisableSR'; Remove = $true }
            )
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\SystemRestore'; Name = 'DisableSR'; Value = 1; Type = 'DWord' }
            )
        }
    }

    TimerResolution = @{
        Group     = 'General'
        Label       = '高精度计时器请求'
        Description = '启用时允许程序请求高精度计时器并创建计时任务，关闭时清理。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -Name 'GlobalTimerResolutionRequests' -ErrorAction SilentlyContinue).GlobalTimerResolutionRequests
            if ($v -eq 1) { 'Enabled' } else { 'Disabled' }
        }
        Apply     = {
            param([string] $Mode)
            $kernel = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel'
            if ($Mode -eq 'Disabled') {
                Remove-ItemProperty -Path $kernel -Name 'GlobalTimerResolutionRequests' -ErrorAction SilentlyContinue
                Stop-Process -Name SetTimerResolution -Force -ErrorAction SilentlyContinue
                Start-Process -FilePath 'schtasks.exe' -ArgumentList '/delete','/tn','"Force Timer Resolution"','/f' -WindowStyle Hidden -Wait
            } else {
                Set-AtlasRegistryValue -Path $kernel -Name 'GlobalTimerResolutionRequests' -Value 1 -Type DWord
                $xml = Join-Path $env:windir 'AtlasModules\Other\Force Timer Resolution.xml'
                Start-Process -FilePath 'schtasks.exe' -ArgumentList '/create','/tn','"Force Timer Resolution"','/xml',"`"$xml`"",'/f' -WindowStyle Hidden -Wait
                Start-Process -FilePath 'schtasks.exe' -ArgumentList '/run','/tn','"Force Timer Resolution"' -WindowStyle Hidden -Wait
            }
        }
    }

    UpdateNotifications = @{
        Group     = 'General'
        Label       = '更新通知与重启提醒'
        Description = '控制 Windows 更新重启提醒与通知显示级别。'
        Modes     = @('Enabled', 'Disabled')
        Default   = 'Enabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' -Name 'SetAutoRestartNotificationDisable' -ErrorAction SilentlyContinue).SetAutoRestartNotificationDisable
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
            $ux = 'HKLM:\SOFTWARE\Microsoft\WindowsUpdate\UX\Settings'
            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path $wu -Name 'SetAutoRestartNotificationDisable' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $ux -Name 'RestartNotificationsAllowed2' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $wu -Name 'SetUpdateNotificationLevel' -Value 2 -Type DWord
            } else {
                @('SetAutoRestartNotificationDisable','SetUpdateNotificationLevel') | ForEach-Object {
                    Remove-ItemProperty -Path $wu -Name $_ -ErrorAction SilentlyContinue
                }
                Remove-ItemProperty -Path $ux -Name 'RestartNotificationsAllowed2' -ErrorAction SilentlyContinue
            }
        }
    }

    WebSearch = @{
        Group     = 'General'
        Label       = '搜索框 Web 搜索'
        Description = '禁用时关闭 Bing 与云端搜索建议并隐藏任务栏搜索框；启用时恢复搜索框。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search' -Name 'DisableWebSearch' -ErrorAction SilentlyContinue).DisableWebSearch
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)

            $pol  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search'
            $hcuSearch = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search'
            $hcuSearchSettings = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\SearchSettings'
            $hcuPol = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer'

            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path $pol -Name 'AllowSearchToUseLocation' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearch -Name 'BingSearchEnabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearchSettings -Name 'IsAADCloudSearchEnabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearchSettings -Name 'IsDeviceSearchHistoryEnabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearchSettings -Name 'IsMSACloudSearchEnabled' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearchSettings -Name 'SafeSearchMode' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $pol -Name 'ConnectedSearchUseWeb' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $pol -Name 'DisableWebSearch' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hcuPol -Name 'DisableSearchBoxSuggestions' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearch -Name 'SearchboxTaskbarMode' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $pol -Name 'EnableDynamicContentInWSB' -Value 0 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearchSettings -Name 'IsDynamicSearchBoxEnabled' -Value 0 -Type DWord
            } else {
                Remove-ItemProperty -Path $hcuSearch -Name 'BingSearchEnabled' -ErrorAction SilentlyContinue
                @('IsAADCloudSearchEnabled','IsDeviceSearchHistoryEnabled','IsMSACloudSearchEnabled','SafeSearchMode') | ForEach-Object {
                    Remove-ItemProperty -Path $hcuSearchSettings -Name $_ -ErrorAction SilentlyContinue
                }
                @('ConnectedSearchUseWeb','DisableWebSearch','EnableDynamicContentInWSB') | ForEach-Object {
                    Remove-ItemProperty -Path $pol -Name $_ -ErrorAction SilentlyContinue
                }
                Remove-ItemProperty -Path $hcuPol -Name 'DisableSearchBoxSuggestions' -ErrorAction SilentlyContinue
                Set-AtlasRegistryValue -Path $hcuSearchSettings -Name 'IsDynamicSearchBoxEnabled' -Value 1 -Type DWord
                Set-AtlasRegistryValue -Path $hcuSearch -Name 'SearchboxTaskbarMode' -Value 2 -Type DWord
            }
        }
    }

    Widgets = @{
        Group     = 'General'
        Label       = '小组件与新闻资讯'
        Description = '禁用 Windows 小组件、新闻与兴趣信息流。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds' -Name 'EnableFeeds' -ErrorAction SilentlyContinue).EnableFeeds
            if ($v -eq 0) { 'Disabled' } else { 'Enabled' }
        }
        Registry  = @{
            'Disabled' = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds'; Name = 'EnableFeeds'; Value = 0; Type = 'DWord' }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Name = 'AllowNewsAndInterests'; Value = 0; Type = 'DWord' }
            )
            'Enabled'  = @(
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Feeds'; Name = 'EnableFeeds'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh'; Name = 'AllowNewsAndInterests'; Remove = $true }
            )
        }
    }

    WindowsSpotlight = @{
        Group     = 'General'
        Label       = 'Windows 聚焦（Spotlight）'
        Description = '禁用锁屏与桌面聚焦建议内容及相关轮播开关。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -Path 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' -Name 'DisableWindowsSpotlightFeatures' -ErrorAction SilentlyContinue).DisableWindowsSpotlightFeatures
            if ($v -eq 1) { 'Disabled' } else { 'Enabled' }
        }
        Apply     = {
            param([string] $Mode)
            $hklmPol = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'
            $hcuPol  = 'HKCU:\SOFTWARE\Policies\Microsoft\Windows\CloudContent'
            $cdm     = 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
            $hdi     = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons\NewStartPanel'

            $polNames = @('DisableWindowsSpotlightFeatures','DisableWindowsSpotlightWindowsWelcomeExperience',
                'DisableWindowsSpotlightOnActionCenter','DisableWindowsSpotlightOnSettings','DisableThirdPartySuggestions')
            $cdmNames = @('ContentDeliveryAllowed','FeatureManagementEnabled','SubscribedContentEnabled','SubscribedContent-338387Enabled','RotatingLockScreenOverlayEnabled')

            if ($Mode -eq 'Disabled') {
                Set-AtlasRegistryValue -Path $hklmPol -Name 'DisableCloudOptimizedContent' -Value 1 -Type DWord
                foreach ($n in $polNames) { Set-AtlasRegistryValue -Path $hcuPol -Name $n -Value 1 -Type DWord }
                foreach ($n in $cdmNames) { Set-AtlasRegistryValue -Path $cdm -Name $n -Value 0 -Type DWord }
                Set-AtlasRegistryValue -Path $hdi -Name '{2cc5ca98-6485-489a-920e-b3e88a6ccce3}' -Value 1 -Type DWord
            } else {
                Remove-ItemProperty -Path $hklmPol -Name 'DisableCloudOptimizedContent' -ErrorAction SilentlyContinue
                foreach ($n in $polNames) { Remove-ItemProperty -Path $hcuPol -Name $n -ErrorAction SilentlyContinue }
                foreach ($n in $cdmNames) { Set-AtlasRegistryValue -Path $cdm -Name $n -Value 1 -Type DWord }
                Set-AtlasRegistryValue -Path $hdi -Name '{2cc5ca98-6485-489a-920e-b3e88a6ccce3}' -Value 0 -Type DWord
            }
        }
    }

    Workplace = @{
        Group     = 'General'
        Label       = '工作区（Phone Link 设置页）'
        Description = '在设置中隐藏或显示工作区与手机连接页面。'
        Modes     = @('Disabled', 'Enabled')
        Default   = 'Disabled'
        AutoApply = $false
        Detect    = { $null }
        Apply     = {
            param([string] $Mode)
            $settingsPages = Join-Path $env:windir 'AtlasModules\Scripts\settingsPages.cmd'
            if ($Mode -eq 'Disabled') {
                Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "call `"$settingsPages`" /hide workplace /silent" -WindowStyle Hidden -Wait
            } else {
                Start-Process -FilePath 'cmd.exe' -ArgumentList '/c', "call `"$settingsPages`" /unhide workplace /silent" -WindowStyle Hidden -Wait
            }
        }
    }

}
