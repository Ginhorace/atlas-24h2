# ================================================================
#  Atlas Settings - single manual entry point
#
#  Usage:
#    AtlasSettings.ps1                                   interactive menu
#    AtlasSettings.ps1 -List                             list every setting
#    AtlasSettings.ps1 -Name WebSearch -Mode Disabled    apply one setting
#    AtlasSettings.ps1 -Defaults                        apply every default
#
#  -Mode takes the PascalCase state name shown by -List. Numbers are not
#  accepted on purpose: the value has to be readable in the AME log.
# ================================================================

#Requires -Version 5.1
[CmdletBinding()]
param(
    [string] $Name,
    [string] $Mode,
    [switch] $Defaults,
    [switch] $List
)

$ErrorActionPreference = 'Stop'

$windir = [Environment]::GetFolderPath('Windows')
$modulePath = Join-Path $windir 'AtlasModules\Scripts\Modules\Settings\Settings.psm1'

# Fallback for running straight from the repository during development.
if (-not (Test-Path -LiteralPath $modulePath)) {
    $modulePath = Join-Path $PSScriptRoot 'Modules\Settings\Settings.psm1'
}

Import-Module -Name $modulePath -Force

$groupLabels = @{
    'General'   = '常规'
    'Interface' = '界面'
    'Advanced'  = '高级'
    'Security'  = '安全'
}

$modeLabels = @{
    'Enabled'              = '启用'
    'Disabled'             = '禁用'
    'Default'              = '默认'
    'WindowsDefault'       = 'Windows 默认'
    'Atlas'                = 'Atlas 精简'
    'Full'                 = '完整'
    'Minimal'              = '最小化'
    'AllOff'               = '全部关闭'
    'AllOn'                = '全部开启'
    'Removed'              = '移除'
    'Added'                = '添加'
    'Shown'                = '显示'
    'Hidden'               = '隐藏'
    'Allowed'              = '允许'
    'Disallowed'           = '禁止'
    'Classic'              = '经典'
    'None'                 = '无'
    'Restored'             = '恢复'
    'Old'                  = '旧版'
    'New'                  = '新版'
    'Modern'               = '现代'
    'Standard'             = '标准'
    'Legacy'               = '传统'
    'Basic'                = '基础'
    'WithWindowsTerminal'  = '带 Windows 终端'
}

if ($List) {
    Get-AtlasSetting | Format-Table Group, Name, Label, Description, ModesText, Default, AutoApply -AutoSize
    exit 0
}

# ----------------------------------------------------------------
#  Elevation - everything below writes HKLM
# ----------------------------------------------------------------

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $argList = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($Name) { $argList += " -Name `"$Name`" -Mode `"$Mode`"" }
    elseif ($Defaults) { $argList += ' -Defaults' }
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList
    exit
}

if ($Name) {
    if (-not $Mode) { throw '-Mode is required when -Name is given' }
    Set-AtlasSetting -Name $Name -Mode $Mode
    Update-AtlasShell -Setting $Name
    exit 0
}

if ($Defaults) {
    $failed = Invoke-AtlasDefaults
    if ($failed -eq 0) { Update-AtlasShell -Setting 'Defaults' }
    exit $failed
}

# ----------------------------------------------------------------
#  Interactive menu
# ----------------------------------------------------------------

function Get-DisplayMode {
    param([string] $ModeName)
    if ($modeLabels.ContainsKey($ModeName)) { return $modeLabels[$ModeName] }
    return $ModeName
}

function Show-AtlasMenu {
    param(
        [Parameter(Mandatory)][string] $Title,
        [Parameter(Mandatory)][string[]] $Items,
        [string] $Note
    )

    while ($true) {
        Clear-Host
        Write-Host ''
        Write-Host "  $Title" -ForegroundColor Cyan
        Write-Host ('  ' + ('-' * $Title.Length)) -ForegroundColor DarkCyan
        if ($Note) {
            Write-Host "  功能: $Note" -ForegroundColor Gray
        }
        Write-Host ''
        for ($i = 0; $i -lt $Items.Count; $i++) {
            Write-Host ('  {0,2}) {1}' -f ($i + 1), $Items[$i])
        }
        Write-Host ''
        Write-Host '   0) 返回' -ForegroundColor DarkGray
        Write-Host ''

        $selection = Read-Host '  请选择'
        if ($selection -eq '0' -or $selection -eq 'q' -or $selection -eq '') { return -1 }

        $number = 0
        if ([int]::TryParse($selection, [ref] $number)) {
            if ($number -ge 1 -and $number -le $Items.Count) { return ($number - 1) }
        }

        Write-Host '  无效选择。' -ForegroundColor Yellow
        Start-Sleep -Milliseconds 700
    }
}

while ($true) {
    $groups = @(Get-AtlasGroup)
    $groupMenu = @($groups | ForEach-Object { if ($groupLabels.ContainsKey($_)) { $groupLabels[$_] } else { $_ } })
    $groupIndex = Show-AtlasMenu -Title 'Atlas 设置' -Items $groupMenu
    if ($groupIndex -lt 0) { break }
    $group = $groups[$groupIndex]
    $groupTitle = $groupMenu[$groupIndex]

    while ($true) {
        $settings = @(Get-AtlasSetting -Group $group)
        $labels = @()
        foreach ($setting in $settings) {
            $state = Get-AtlasSettingState -Name $setting.Name
            if (-not $state) { $stateText = '未知' } else { $stateText = Get-DisplayMode $state }
            $line = '{0} [{1}]' -f $setting.Label, $stateText
            if ($setting.Description) { $line += "`n        功能: $($setting.Description)" }
            $labels += $line
        }

        $itemIndex = Show-AtlasMenu -Title $groupTitle -Items $labels
        if ($itemIndex -lt 0) { break }
        $item = $settings[$itemIndex]

        while ($true) {
            $current = Get-AtlasSettingState -Name $item.Name
            $modeLabelsList = @()
            foreach ($m in $item.Modes) {
                $display = Get-DisplayMode $m
                $tags = @()
                if ($m -eq $item.Default) { $tags += '默认' }
                if ($m -eq $current) { $tags += '当前' }
                if ($tags.Count -gt 0) { $modeLabelsList += ('{0} ({1})' -f $display, ($tags -join '，')) }
                else { $modeLabelsList += $display }
            }

            $modeIndex = Show-AtlasMenu -Title $item.Label -Items $modeLabelsList -Note $item.Description
            if ($modeIndex -lt 0) { break }

            $chosen = $item.Modes[$modeIndex]
            try {
                Set-AtlasSetting -Name $item.Name -Mode $chosen
                Update-AtlasShell -Setting $item.Name
                Read-Host '  已应用，按回车继续'
            } catch {
                Write-Host ("  失败: {0}" -f $_.Exception.Message) -ForegroundColor Red
                Read-Host '  按回车继续'
            }
            break
        }
    }
}
