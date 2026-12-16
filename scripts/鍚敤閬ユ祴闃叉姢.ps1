# ================================================================
#  启用遥测防护（6 个应用合一，逐项检查后询问是否补齐）
#
#  这些软件都在系统装完、Atlas 装完之后才安装，playbook 执行时它们的
#  服务 / 策略 / 计划任务还不存在，所以不能放进默认流程。装完对应软件
#  后手动运行本脚本。
#
#  支持的应用（-App 可用前缀简写：am / ch / ed / nv / of / vi，all 表示全部）：
#    amd          AMD 用户体验计划（AUEP 服务、AMDInstallLauncher 任务）
#    chrome       Chrome 遥测策略 5 条 + IFEO 拦截清理工具
#    edge         Edge 遥测策略（HKLM/HKCU 双写）+ SmartScreen 两项
#    nvidia       NvTelemetryContainer 服务、3 个 NvTm* 任务、NCP 遥测开关
#    office       Office 遥测 5 条 + 4 个遥测任务 + Office AI 6 项（只读）
#    visualstudio VS 遥测开关、Feedback 3 项、SQM、收集器服务
#
#  用法：
#    powershell -EP Bypass -File .\启用遥测防护.ps1                  # 全部应用
#    powershell -EP Bypass -File .\启用遥测防护.ps1 -App office      # 只跑 Office
#    powershell -EP Bypass -File .\启用遥测防护.ps1 -App of,ed -Yes  # 两个应用，全自动确认
#
#  参数简写：
#    -a App / -y Yes / -n NoPause
#
#  说明：脚本会自提权（需要写 HKLM 与计划任务）。未安装的软件自动跳过。
# ================================================================

param(
    [Alias('a')][string[]]$App,
    [Alias('y')][switch]$Yes,
    [Alias('n')][switch]$NoPause
)

$ErrorActionPreference = 'Continue'

# ---------------- 自提权 ----------------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host ''
    Write-Host '[!] 需要管理员权限，正在请求提权，请在弹窗中点「是」 ...' -ForegroundColor Yellow
    Write-Host ''
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"'))
    if ($App) { foreach ($x in $App) { $argList += @('-App', ('"' + $x + '"')) } }
    if ($Yes) { $argList += '-Yes' }
    if ($NoPause) { $argList += '-NoPause' }
    try {
        Start-Process -FilePath (Get-Process -Id $PID).Path -Verb RunAs -ArgumentList $argList
    } catch {
        Write-Host '[x] 提权被取消，请手动右键 -> 以管理员身份运行。' -ForegroundColor Red
        Read-Host '按回车键退出'
    }
    exit
}

# ================================================================
#  公共助手
# ================================================================

function New-Result {
    param($Name, $Ok, $Detail, $Fix, $Note)
    [pscustomobject]@{ Name = $Name; Ok = $Ok; Detail = $Detail; Fix = $Fix; Note = $Note }
}

function Get-RegValue {
    param([string]$Path, [string]$Name = '')
    try { return [Microsoft.Win32.Registry]::GetValue($Path, $Name, $null) } catch { return $null }
}

function Set-RegValue {
    param([string]$Path, [string]$Name, $Data, [string]$Kind = 'DWord')
    $vv = [Microsoft.Win32.RegistryValueKind]::DWord
    if ($Kind -eq 'String') { $vv = [Microsoft.Win32.RegistryValueKind]::String }
    [Microsoft.Win32.Registry]::SetValue($Path, $Name, $Data, $vv)
}

# 修复块必须在生成时就固定参数，否则闭包会指向循环的最后一个元素
function New-RegFixBlock {
    param([string]$Path, [string]$Name, $Data, [string]$Kind = 'DWord')
    $sb = { Set-RegValue $Path $Name $Data $Kind }
    return $sb.GetNewClosure()
}

function New-TaskFixBlock {
    param([string]$Name)
    $sb = { Disable-TaskSafe $Name }
    return $sb.GetNewClosure()
}

function Set-ServiceStart {
    param([string]$Name, [int]$Start)
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $Name
    if (-not (Test-Path $key)) { return $false }
    try {
        Set-ItemProperty -Path $key -Name 'Start' -Value $Start -Type DWord -ErrorAction Stop
        return $true
    } catch { return $false }
}

function Get-ServiceStart {
    param([string]$Name)
    $key = 'HKLM:\SYSTEM\CurrentControlSet\Services\' + $Name
    if (-not (Test-Path $key)) { return $null }
    return (Get-ItemProperty -Path $key -Name 'Start' -ErrorAction SilentlyContinue).Start
}

function Stop-ServiceSafe {
    param([string]$Name)
    $svc = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if (-not $svc) { return }
    try { Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue } catch { }
}

function Get-TaskState {
    param([string]$Name)
    $t = Get-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $t) { return 'Missing' }
    return [string]$t.State
}

function Disable-TaskSafe {
    param([string]$Name)
    $t = Get-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $t) { return $false }
    try { Stop-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction SilentlyContinue } catch { }
    try {
        Disable-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -ErrorAction Stop | Out-Null
        return $true
    } catch { return $false }
}

function Read-YesNo {
    param([string]$Prompt)
    if ($Yes) {
        Write-Host '  -> 自动确认（-Yes）' -ForegroundColor DarkGray
        return $true
    }
    $a = Read-Host "  $Prompt [Y/N]"
    return ($a -match '^(y|yes)$')
}

# 统一流程：未安装则跳过；否则列出未通过项 -> 询问 -> 应用 -> 复验
# 暂停由主流程在所有应用跑完后统一处理
function Invoke-AppTelemetry {
    param(
        [string]$Title,
        [bool]$Installed,
        [string]$DetectNote,
        [scriptblock]$GetChecks,
        [string]$Footer
    )

    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host ("  {0}" -f $Title) -ForegroundColor Cyan
    if ($DetectNote) { Write-Host ("  {0}" -f $DetectNote) -ForegroundColor DarkGray }
    Write-Host '============================================================' -ForegroundColor Cyan

    if (-not $Installed) {
        Write-Host '  未检测到该软件，跳过。' -ForegroundColor DarkGray
        if ($Footer) { Write-Host ("  {0}" -f $Footer) -ForegroundColor DarkGray }
        return
    }

    $results = @(& $GetChecks)
    # Fix 为 $null 的未通过项属「只读检查」：只报告，不参与询问与复验
    $failing = @($results | Where-Object { -not $_.Ok -and $null -ne $_.Fix })
    $inspectOnly = @($results | Where-Object { -not $_.Ok -and $null -eq $_.Fix })

    foreach ($r in $results) {
        if ($r.Ok) {
            Write-Host ("  [OK]   {0}  ({1})" -f $r.Name, $r.Detail) -ForegroundColor Green
        } else {
            Write-Host ("  [..]   {0}  ({1})" -f $r.Name, $r.Detail) -ForegroundColor Yellow
            if ($r.Note) { Write-Host ("         {0}" -f $r.Note) -ForegroundColor DarkGray }
        }
    }

    if ($failing.Count -eq 0) {
        Write-Host ''
        if ($inspectOnly.Count -gt 0) {
            Write-Host ("  无可自动修复项；{0} 项为只读检查（见上），脚本不修改。" -f $inspectOnly.Count) -ForegroundColor DarkGray
        } else {
            Write-Host '  全部符合，无需修改。' -ForegroundColor Green
        }
    } else {
        Write-Host ''
        Write-Host ("  待应用：{0} 项" -f $failing.Count) -ForegroundColor Yellow

        if (Read-YesNo ("是否应用这 {0} 项？" -f $failing.Count)) {
            foreach ($r in $failing) {
                if ($null -eq $r.Fix) { continue }
                try {
                    & $r.Fix
                    Write-Host ("  [>>]   {0}" -f $r.Name) -ForegroundColor Cyan
                } catch {
                    Write-Host ("  [x]    {0}  -> {1}" -f $r.Name, $_.Exception.Message) -ForegroundColor Red
                }
            }

            $after = @(& $GetChecks)
            $left = @($after | Where-Object { -not $_.Ok -and $null -ne $_.Fix })
            if ($left.Count -eq 0) {
                Write-Host ''
                Write-Host '  复验通过。' -ForegroundColor Green
            } else {
                Write-Host ''
                Write-Host ("  复验仍有 {0} 项未通过：" -f $left.Count) -ForegroundColor Red
                foreach ($l in $left) { Write-Host ("    - {0}  ({1})" -f $l.Name, $l.Detail) -ForegroundColor Red }
            }
        } else {
            Write-Host '  已跳过。' -ForegroundColor DarkGray
        }
    }

    if ($Footer) {
        Write-Host ''
        Write-Host ("  {0}" -f $Footer) -ForegroundColor DarkGray
    }
}

# ================================================================
#  AMD：用户体验计划（AUEP）
#
#  不处理的项：
#    - AMD Crash Defender Service：崩溃防护，记录并上报崩溃转储，但同时也负责
#      崩溃后恢复；不属于遥测，禁用有副作用
#    - AMD External Events Utility：热键 / FreeSync 事件服务
#    - Radeon Software Host Service / StartCN：启动控制面板用
# ================================================================

function Test-AMDInstalled {
    $gpu = Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue |
           Where-Object { $_.Name -match 'AMD|Radeon' }
    if ($gpu) { return $true }
    if (Test-Path 'HKLM:\SOFTWARE\AMD\CN') { return $true }
    if (Get-Service -Name 'AUEP*' -ErrorAction SilentlyContinue) { return $true }
    return $false
}

function Get-AMDChecks {
    $out = @()

    $auepServices = Get-Service -Name 'AUEP*' -ErrorAction SilentlyContinue
    if (-not $auepServices) {
        $out += New-Result 'AUEP 服务' $true '不存在（未加入用户体验计划，或驱动不含该组件）' $null '无需处理'
    } else {
        foreach ($s in $auepServices) {
            $st = Get-ServiceStart $s.Name
            $name = $s.Name
            $sb = {
                Set-ServiceStart $name 4 | Out-Null
                Stop-ServiceSafe $name
            }.GetNewClosure()
            $out += New-Result ("服务 {0} = 4" -f $s.Name) ($st -eq 4) ("当前：{0}" -f $st) `
                              $sb '用户体验计划启动器，禁用后不再收集使用数据'
        }
    }

    foreach ($t in @('AMDInstallLauncher')) {
        $st = Get-TaskState $t
        if ($st -eq 'Missing') {
            $out += New-Result ("计划任务 {0}" -f $t) $true '不存在（无需处理）' $null '首次安装驱动时才会出现'
        } else {
            $out += New-Result ("计划任务 {0}" -f $t) ($st -eq 'Disabled') ("当前：{0}" -f $st) `
                              (New-TaskFixBlock $t) '它负责在后台安装 AUEP'
        }
    }

    return $out
}

# ================================================================
#  Google Chrome
#
#  不搬的项（来自 Optimizer 的同名选项）：
#    - ExtensionManifestV2Availability = 2：是「允许 MV2 扩展」，与遥测无关
# ================================================================

function Test-ChromeInstalled {
    # App Paths 的值必须指向真实存在的文件，否则是残留
    foreach ($key in @('HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe',
                       'HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe',
                       'HKEY_CURRENT_USER\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe')) {
        $v = Get-RegValue $key ''
        if ($v -and (Test-Path $v)) { return $true }
    }

    foreach ($exe in @('C:\Program Files\Google\Chrome\Application\chrome.exe',
                       'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe')) {
        if (Test-Path $exe) { return $true }
    }

    return $false
}

function Get-ChromeChecks {
    $out = @()
    $base = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Google\Chrome'

    $pairs = @(
        @{ Name = 'MetricsReportingEnabled';       Data = 0; Desc = '不上报使用统计' },
        @{ Name = 'ChromeCleanupReportingEnabled'; Data = 0; Desc = '不上报清理工具结果' },
        @{ Name = 'ChromeCleanupEnabled';          Data = 0; Desc = '关闭内置清理工具' },
        @{ Name = 'UserFeedbackAllowed';           Data = 0; Desc = '禁止用户反馈上报' },
        @{ Name = 'DeviceMetricsReportingEnabled'; Data = 0; Desc = '不上报设备指标' }
    )

    foreach ($p in $pairs) {
        $cur = Get-RegValue $base $p.Name
        $ok = ($null -ne $cur) -and ([int]$cur -eq [int]$p.Data)
        $out += New-Result ("{0} = {1}" -f $p.Name, $p.Data) $ok `
                          ("当前：{0}" -f $(if ($null -eq $cur) { '不存在' } else { $cur })) `
                          (New-RegFixBlock $base $p.Name $p.Data 'DWord') $p.Desc
    }

    $ifeo = 'HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\software_reporter_tool.exe'
    $dbg = Get-RegValue $ifeo 'Debugger'
    $out += New-Result 'IFEO 拦截 software_reporter_tool.exe' ($dbg -eq '%windir%\System32\taskkill.exe') `
                      ("当前：{0}" -f $(if ($null -eq $dbg) { '未设置' } else { $dbg })) `
                      (New-RegFixBlock $ifeo 'Debugger' '%windir%\System32\taskkill.exe' 'String') `
                      '会让 Chrome 的清理工具完全无法运行，收益有限'

    return $out
}

# ================================================================
#  Microsoft Edge
#
#  Atlas 的「Edge 精简」只写 HKLM 侧策略，缺少 HKCU 镜像与几条遥测专用
#  开关，本段把完整清单补上（HKLM 与 HKCU 双写，Edge 两个位置都会读）。
#
#  故意不做：
#    - ExtensionManifestV2Availability = 2：那是「允许 MV2 扩展」
#    - SmartScreen 两项单独放在末尾：REG_SZ，且属于安全降级，仅在系统级
#      SmartScreen 已关闭时才值得做
# ================================================================

function Test-EdgeInstalled {
    $paths = @(
        'HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\msedge.exe',
        'HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\msedge.exe'
    )
    foreach ($k in $paths) {
        $v = Get-RegValue $k ''
        if ($v -and (Test-Path $v)) { return $true }
    }

    foreach ($exe in @('C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
                       'C:\Program Files\Microsoft\Edge\Application\msedge.exe')) {
        if (Test-Path $exe) { return $true }
    }

    return $false
}

function Get-EdgeChecks {
    $out = @()

    $hklm = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\Edge'
    $hkcu = 'HKEY_CURRENT_USER\SOFTWARE\Policies\Microsoft\Edge'
    $booksHklm = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\MicrosoftEdge\BooksLibrary'
    $booksHkcu = 'HKEY_CURRENT_USER\SOFTWARE\Policies\Microsoft\MicrosoftEdge\BooksLibrary'

    $pairs = @(
        @{ Path = $hklm; Name = 'PersonalizationReportingEnabled';      Data = 0; Desc = '不上报个性化数据（HKLM）' },
        @{ Path = $hkcu; Name = 'PersonalizationReportingEnabled';      Data = 0; Desc = '同上（HKCU 镜像）' },
        @{ Path = $hklm; Name = 'UserFeedbackAllowed';                  Data = 0; Desc = '关闭用户反馈上报（HKLM）' },
        @{ Path = $hkcu; Name = 'UserFeedbackAllowed';                  Data = 0; Desc = '同上（HKCU 镜像）' },
        @{ Path = $hklm; Name = 'MetricsReportingEnabled';              Data = 0; Desc = '不上报使用统计（HKLM）' },
        @{ Path = $hkcu; Name = 'MetricsReportingEnabled';              Data = 0; Desc = '同上（HKCU 镜像）' },
        @{ Path = $booksHklm; Name = 'EnableExtendedBooksTelemetry';    Data = 0; Desc = '关闭电子书遥测（HKLM）' },
        @{ Path = $booksHkcu; Name = 'EnableExtendedBooksTelemetry';    Data = 0; Desc = '同上（HKCU 镜像）' },
        @{ Path = $hklm; Name = 'DiagnosticData';                       Data = 0; Desc = '诊断数据级别为关' },
        @{ Path = $hklm; Name = 'Edge3PSerpTelemetryEnabled';           Data = 0; Desc = '不向第三方搜索引擎发送遥测' },
        @{ Path = $hklm; Name = 'SpotlightExperiencesAndRecommendationsEnabled'; Data = 0; Desc = '关闭推荐与 Spotlight（HKLM）' },
        @{ Path = $hkcu; Name = 'SpotlightExperiencesAndRecommendationsEnabled'; Data = 0; Desc = '同上（HKCU 镜像）' },
        @{ Path = $hklm; Name = 'HubsSidebarEnabled';                   Data = 0; Desc = '关闭发现栏/侧边栏（HKLM）' },
        @{ Path = $hkcu; Name = 'HubsSidebarEnabled';                   Data = 0; Desc = '同上（HKCU 镜像）' },
        @{ Path = $hklm; Name = 'WebWidgetAllowed';                     Data = 0; Desc = '关闭小组件' },
        @{ Path = $hklm; Name = 'DefaultBrowserSettingsCampaignEnabled'; Data = 0; Desc = '关闭「设为默认浏览器」推广' }
    )

    foreach ($p in $pairs) {
        $cur = Get-RegValue $p.Path $p.Name
        $ok = ($null -ne $cur) -and ([int]$cur -eq [int]$p.Data)
        $out += New-Result ("{0} ({1})" -f $p.Name, $(if ($p.Path -like '*CURRENT_USER*') { 'HKCU' } else { 'HKLM' })) $ok `
                          ("当前：{0}" -f $(if ($null -eq $cur) { '不存在' } else { $cur })) `
                          (New-RegFixBlock $p.Path $p.Name $p.Data 'DWord') $p.Desc
    }

    # Edge 自己的 SmartScreen 开关是 REG_SZ，与上面的 DWORD 列表分开处理
    $edgeUi = 'HKEY_CURRENT_USER\Software\Microsoft\Edge'
    foreach ($s in @(
        @{ Name = 'SmartScreenEnabled';    Desc = '关闭 Edge 的信誉拦截（需系统级 SmartScreen 已关）' },
        @{ Name = 'SmartScreenPuaEnabled'; Desc = '关闭 Edge 的潜在不需要应用拦截' }
    )) {
        $cur = Get-RegValue $edgeUi $s.Name
        $out += New-Result ("{0} (HKCU Edge)" -f $s.Name) ($cur -eq '0') `
                          ("当前：{0}" -f $(if ($null -eq $cur) { '不存在' } else { $cur })) `
                          (New-RegFixBlock $edgeUi $s.Name '0' 'String') $s.Desc
    }

    return $out
}

# ================================================================
#  NVIDIA
#
#  不处理的项：
#    - NVIDIA Display Container LS（NVDisplay.ContainerLocalSystem）：显示容器，
#      不是遥测服务，禁用会连带影响控制面板
#    - 右键菜单项：与遥测无关
# ================================================================

function Test-NvidiaInstalled {
    if ($null -ne (Get-ServiceStart 'NvTelemetryContainer')) { return $true }
    if (Get-Service -Name 'NVDisplay.ContainerLocalSystem' -ErrorAction SilentlyContinue) { return $true }
    if (Test-Path 'HKLM:\SOFTWARE\NVIDIA Corporation') { return $true }
    return $false
}

function Get-NvidiaChecks {
    $out = @()

    $svcStart = Get-ServiceStart 'NvTelemetryContainer'
    if ($null -eq $svcStart) {
        $out += New-Result '服务 NvTelemetryContainer' $true '不存在（新驱动已合并）' $null '无需处理'
    } else {
        $out += New-Result '服务 NvTelemetryContainer = 4' ($svcStart -eq 4) ("当前：{0}" -f $svcStart) {
            Set-ServiceStart 'NvTelemetryContainer' 4 | Out-Null
            & sc.exe stop NvTelemetryContainer | Out-Null
        } '驱动遥测上报服务'
    }

    foreach ($t in @('NvTmRepOnLogon_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}',
                     'NvTmRep_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}',
                     'NvTmMon_{B2FE1952-0186-46C3-BAEC-A80AA35AC5B8}')) {
        $st = Get-TaskState $t
        if ($st -eq 'Missing') {
            $out += New-Result ("计划任务 {0}" -f $t) $true '不存在（驱动版本不同）' $null '无需处理'
        } else {
            $out += New-Result ("计划任务 {0}" -f $t) ($st -eq 'Disabled') ("当前：{0}" -f $st) `
                              (New-TaskFixBlock $t) '驱动遥测任务'
        }
    }

    $ncp = 'HKEY_CURRENT_USER\Software\NVIDIA Corporation\NVControlPanel2\Client'
    $cur = Get-RegValue $ncp 'OptInOrOutPreference'
    $out += New-Result '控制面板 OptInOrOutPreference = 0' (($null -ne $cur) -and ([int]$cur -eq 0)) `
                      ("当前：{0}" -f $(if ($null -eq $cur) { '不存在' } else { $cur })) `
                      (New-RegFixBlock $ncp 'OptInOrOutPreference' 0 'DWord') '仅对当前用户生效'

    return $out
}

# ================================================================
#  Microsoft Office
#
#  遥测 5 条 + 4 个计划任务都写 HKLM（机器级策略），换账户或重装
#  Office 后仍然有效。
#  Office AI 6 项例外：Winhance 写的是 HKCU（用户级），这里只读当前账户，
#  只判断推荐值是否已生效，脚本不修改。
#  注意：本机用 WPS，检测不到 Office 时会直接跳过。
# ================================================================

function Test-OfficeInstalled {
    # Office\16.0 这个键 WPS 与商店 stub 也会建，App Paths\winword.exe 还可能被 WPS 改写
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration') { return $true }
    if (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Office\ClickToRun\Configuration') { return $true }

    $ir = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\16.0\Common\InstallRoot' -ErrorAction SilentlyContinue).Path
    if ($ir -and (Test-Path $ir)) { return $true }

    foreach ($exe in @('C:\Program Files\Microsoft Office\root\Office16\WINWORD.EXE',
                       'C:\Program Files (x86)\Microsoft Office\root\Office16\WINWORD.EXE')) {
        if (Test-Path $exe) { return $true }
    }

    return $false
}

function Get-OfficeChecks {
    $out = @()

    $pairs = @(
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\office\16.0\common';            Name = 'sendcustomerdata'; Data = 0; Desc = '不发送客户数据' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\office\common\clienttelemetry'; Name = 'sendtelemetry';    Data = 3; Desc = '遥测级别设为"仅必需"' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\office\16.0\common';            Name = 'qmenable';         Data = 0; Desc = '关闭客户体验改善计划' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\office\16.0\OSM';               Name = 'EnableLogging';    Data = 0; Desc = '不上报使用数据日志' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\office\16.0\OSM';               Name = 'EnableUpload';     Data = 0; Desc = '不向 OSM 上传解决方案' }
    )

    foreach ($p in $pairs) {
        $cur = Get-RegValue $p.Path $p.Name
        $ok = ($null -ne $cur) -and ([int]$cur -eq [int]$p.Data)
        $out += New-Result ("{0} = {1}" -f $p.Name, $p.Data) $ok `
                          ("当前：{0}" -f $(if ($null -eq $cur) { '不存在' } else { $cur })) `
                          (New-RegFixBlock $p.Path $p.Name $p.Data 'DWord') $p.Desc
    }

    foreach ($t in @('OfficeTelemetryAgentFallBack2016', 'OfficeTelemetryAgentLogOn2016',
                     'OfficeTelemetryAgentFallBack', 'OfficeTelemetryAgentLogOn')) {
        $st = Get-TaskState $t
        if ($st -eq 'Missing') {
            $out += New-Result ("计划任务 {0}" -f $t) $true '不存在（此版本不带）' $null '无需处理'
        } else {
            $out += New-Result ("计划任务 {0}" -f $t) ($st -eq 'Disabled') ("当前：{0}" -f $st) `
                              (New-TaskFixBlock $t) '遥测代理任务'
        }
    }

    # ---- Office AI（仅检查，不修改；取自 Winhance 的 Microsoft Office AI 分组）----
    $aiChecks = @(
        @{ Path = 'HKEY_CURRENT_USER\Software\Policies\Microsoft\office\16.0\common\ai\training';            Name = 'optionalconnectedexperiencesenabled'; Data = 0; Desc = 'Office AI 训练（1/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Policies\Microsoft\office\16.0\common\privacy';                Name = 'controllerconnectedservicesenabled'; Data = 2; Desc = 'Office 连接服务（2/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Policies\Microsoft\office\16.0\common\privacy';                Name = 'usercontentdisabled';                Data = 2; Desc = 'Office 连接服务（2/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\Word\Options';                           Name = 'EnableCopilot';                      Data = 0; Desc = 'Word Copilot（3/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\Excel\Options';                          Name = 'EnableCopilot';                      Data = 0; Desc = 'Excel Copilot（4/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\OneNote\Options\Other';                  Name = 'EnableCopilot';                      Data = 0; Desc = 'OneNote Copilot（5/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\OneNote\Options\Other';                  Name = 'EnableCopilotNotebooks';             Data = 0; Desc = 'OneNote Copilot（5/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\OneNote\Options\Other';                  Name = 'EnableCopilotSkittle';               Data = 0; Desc = 'OneNote Copilot（5/6）' },
        @{ Path = 'HKEY_CURRENT_USER\Software\Policies\Microsoft\office\16.0\common\ai';                     Name = 'contentsafetyserviceenabled';        Data = 0; Desc = 'Office AI 内容安全（6/6）' }
    )

    foreach ($q in $aiChecks) {
        $cur = Get-RegValue $q.Path $q.Name
        $ok = ($null -ne $cur) -and ([int]$cur -eq [int]$q.Data)
        $out += New-Result ("{0} {1} = {2}" -f $q.Desc, $q.Name, $q.Data) $ok `
                          ("当前：{0}" -f $(if ($null -eq $cur) { '不存在' } else { $cur })) `
                          $null '仅检查，脚本不修改'
    }

    return $out
}

# ================================================================
#  Visual Studio
#
#  不搬的项（来自 Optimizer 的同名选项）：
#    - ConcurrentDownloads = 2：是下载并发数，与遥测无关
#    - 服务名硬编码 150：这里用通配符匹配，避免换版本后漏掉
# ================================================================

function Test-VSInstalled {
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\VisualStudio\SxS\VS7') { return $true }
    if (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\VisualStudio\SxS\VS7') { return $true }
    # 只装了 Build Tools 或 VS 已卸载、只剩收集器服务的情况也算
    if (Get-Service -Name 'VSStandardCollectorService*' -ErrorAction SilentlyContinue) { return $true }
    return $false
}

function Get-VSChecks {
    $out = @()

    $pairs = @(
        @{ Path = 'HKEY_CURRENT_USER\Software\Microsoft\VisualStudio\Telemetry';                  Name = 'TurnOffSwitch';             Data = 1; Desc = '关闭 VS 遥测开关' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\VisualStudio\Feedback';         Name = 'DisableFeedbackDialog';     Data = 1; Desc = '禁止反馈弹窗' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\VisualStudio\Feedback';         Name = 'DisableEmailInput';         Data = 1; Desc = '禁止收集邮箱' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\VisualStudio\Feedback';         Name = 'DisableScreenshotCapture';  Data = 1; Desc = '禁止截图上传' },
        @{ Path = 'HKEY_LOCAL_MACHINE\SOFTWARE\Policies\Microsoft\VisualStudio\SQM';              Name = 'OptIn';                     Data = 0; Desc = '退出 SQM' }
    )

    foreach ($p in $pairs) {
        $cur = Get-RegValue $p.Path $p.Name
        $ok = ($null -ne $cur) -and ([int]$cur -eq [int]$p.Data)
        $out += New-Result ("{0} = {1}" -f $p.Name, $p.Data) $ok `
                          ("当前：{0}" -f $(if ($null -eq $cur) { '不存在' } else { $cur })) `
                          (New-RegFixBlock $p.Path $p.Name $p.Data 'DWord') $p.Desc
    }

    foreach ($v in @('14.0', '15.0', '16.0', '17.0')) {
        foreach ($hive in @('HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\VSCommon\' + $v + '\SQM',
                            'HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\VSCommon\' + $v + '\SQM')) {
            $cur = Get-RegValue $hive 'OptIn'
            if ($null -eq $cur) { continue }
            if ([int]$cur -eq 0) { continue }
            $out += New-Result ("VSCommon {0} SQM OptIn = 0" -f $v) $false ("当前：{0}" -f $cur) `
                              (New-RegFixBlock $hive 'OptIn' 0 'DWord') '共用遥测组件'
        }
    }

    $svcs = Get-Service -Name 'VSStandardCollectorService*' -ErrorAction SilentlyContinue
    if (-not $svcs) {
        $out += New-Result '收集器服务' $true '不存在（未安装或版本不同）' $null '无需处理'
    } else {
        foreach ($s in $svcs) {
            $st = Get-ServiceStart $s.Name
            $name = $s.Name
            $sb = {
                $r = Set-ServiceStart $name 4
                if (-not $r) { & sc.exe config $name start= disabled | Out-Null }
            }.GetNewClosure()
            $out += New-Result ("服务 {0} = 4" -f $s.Name) ($st -eq 4) ("当前：{0}" -f $st) `
                              $sb '受保护服务，写不进时会提示未通过'
        }
    }

    return $out
}

# ================================================================
#  主流程
# ================================================================

$apps = [ordered]@{
    amd          = @{
        Title  = 'AMD 遥测（用户体验计划）'
        Test   = { Test-AMDInstalled }
        Checks = { Get-AMDChecks }
        NoteOn = '已检测到 AMD 显卡 / 驱动组件'
        NoteOff = '未检测到 AMD 显卡'
        Footer = 'Crash Defender 与 External Events 不属于遥测，未处理；驱动升级后 AUEP 可能被重新安装，重跑本脚本。'
    }
    chrome       = @{
        Title  = 'Google Chrome 遥测'
        Test   = { Test-ChromeInstalled }
        Checks = { Get-ChromeChecks }
        NoteOn = '已检测到 Chrome'
        NoteOff = '未检测到 Chrome'
        Footer = 'Chrome 需重启后读取策略；便携版不读 HKLM 策略，本脚本对它无效。'
    }
    edge         = @{
        Title  = 'Microsoft Edge 遥测'
        Test   = { Test-EdgeInstalled }
        Checks = { Get-EdgeChecks }
        NoteOn = '已检测到 Edge'
        NoteOff = '未检测到 Edge'
        Footer = '写完需重启 Edge；HubsSidebarEnabled / WebWidgetAllowed 与 Atlas 的「Edge 精简」重叠，重复写入无副作用。'
    }
    nvidia       = @{
        Title  = 'NVIDIA 遥测'
        Test   = { Test-NvidiaInstalled }
        Checks = { Get-NvidiaChecks }
        NoteOn = '已检测到 NVIDIA 组件'
        NoteOff = '未检测到 NVIDIA 组件（本机为 AMD）'
        Footer = '驱动更新后服务与任务可能改名，重跑本脚本即可；显示容器服务不在本脚本范围内。'
    }
    office       = @{
        Title  = 'Office 遥测'
        Test   = { Test-OfficeInstalled }
        Checks = { Get-OfficeChecks }
        NoteOn = '已检测到 Office'
        NoteOff = '未检测到 Office（本机为 WPS）'
        Footer = 'Office 需重启后读取策略；若之后重装或换账户，重跑本脚本。Office AI 6 项只做判断，需自行在 Office 选项里关闭。'
    }
    visualstudio = @{
        Title  = 'Visual Studio 遥测'
        Test   = { Test-VSInstalled }
        Checks = { Get-VSChecks }
        NoteOn = '已检测到 Visual Studio 组件'
        NoteOff = '未检测到 Visual Studio'
        Footer = '收集器服务若写入失败，需手动在「服务」里改启动类型；VS 升级后重跑本脚本。'
    }
}

$allKeys = @($apps.Keys)

# 选应用：无参数时交互式单选一个；带 -App 时支持前缀简写与 all
$selected = @()
if (-not $App) {
    Write-Host ''
    Write-Host '请选择要检查的应用：' -ForegroundColor Cyan
    $menu = @()
    $i = 1
    foreach ($key in $allKeys) {
        Write-Host ("  {0}. {1}" -f $i, $apps[$key].Title) -ForegroundColor Yellow
        $menu += $key
        $i++
    }
    Write-Host ''
    $ans = Read-Host ('输入编号（1-{0}）' -f $allKeys.Count)
    if ($ans -match '^\d+$' -and [int]$ans -ge 1 -and [int]$ans -le $menu.Count) {
        $selected = @($menu[[int]$ans - 1])
    } else {
        Write-Host '无效输入，已退出。' -ForegroundColor Red
        if (-not $NoPause) { Read-Host '按回车键退出' }
        exit 1
    }
} else {
    foreach ($a in $App) {
        if ($a -eq 'all') { $selected += $allKeys; continue }
        $hit = @($allKeys | Where-Object { $_ -like ($a + '*') })
        if ($hit.Count -eq 0) {
            Write-Host ''
            Write-Host ("[x] 未知应用：{0}" -f $a) -ForegroundColor Red
            Write-Host ("    可用：{0}（或 all）" -f ($allKeys -join ', ')) -ForegroundColor Yellow
            if (-not $Yes -and -not $NoPause) { Read-Host '按回车键退出' }
            exit 1
        }
        $selected += $hit
    }
}
$selected = @($allKeys | Where-Object { $selected -contains $_ })

Write-Host ''
Write-Host ("本次检查：{0}" -f ($selected -join ', ')) -ForegroundColor Cyan

foreach ($key in $selected) {
    $a = $apps[$key]
    $installed = [bool](& $a.Test)
    $note = if ($installed) { $a.NoteOn } else { $a.NoteOff }
    Invoke-AppTelemetry -Title $a.Title -Installed $installed -DetectNote $note `
                        -GetChecks $a.Checks -Footer $a.Footer
}

Write-Host ''
Write-Host '全部完成。' -ForegroundColor Cyan

if (-not $Yes -and -not $NoPause) { Read-Host '按回车键退出' }
