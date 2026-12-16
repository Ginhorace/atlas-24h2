# ================================================================
#  SMB 服务器启用环节检查与修复
#
#  用途：安装完 Atlas Playbook（或任何"优化"脚本）后，逐项确认
#        「本机作为 SMB 服务器」所需的每个环节是否都正常，
#        哪一项没通过就询问你是否现在启用。
#
#  检查项：
#    [必需]
#      1. LanmanServer 服务     —— SMB 服务端本体
#      2. 网卡绑定 ms_server    —— 服务端协议是否绑到网卡
#      3. 防火墙规则组          —— 文件和打印机共享是否放行
#      4. 网络位置              —— 公用网络下共享规则不生效
#      5. SMB2/3 协议           —— 服务端协议栈是否启用
#    [可选]（只做服务器时无需关心，不参与未通过统计）
#      6. LanmanWorkstation     —— 访问别人的共享时才需要
#      7. 网卡绑定 ms_msclient  —— 客户端协议
#
#  仅提示、不参与修复的项：已有共享列表、匿名访问策略、SMB1 状态。
#
#  用法：
#    右键 -> 使用 PowerShell 运行；或
#    powershell -EP Bypass -File .\启用SMB服务.ps1
#    加 -Yes 可自动修复全部未通过项，不再逐项询问
# ================================================================

param(
    [switch]$Yes
)

$ErrorActionPreference = 'Continue'

# ---------------- 管理员权限 ----------------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host ''
    Write-Host '[!] 需要管理员权限，正在请求提权，请在弹窗中点「是」 ...' -ForegroundColor Yellow
    Write-Host ''
    try {
        Start-Process -FilePath (Get-Process -Id $PID).Path `
                      -Verb RunAs `
                      -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"')
    } catch {
        Write-Host '[x] 提权被取消，请手动右键 -> 以管理员身份运行。' -ForegroundColor Red
        Read-Host '按回车键退出'
    }
    exit
}

# ---------------- 检查逻辑 ----------------
function New-Result {
    param($Name, $Ok, $Detail, $Fix, $Note, [switch]$Optional)
    [pscustomobject]@{ Name = $Name; Ok = $Ok; Detail = $Detail; Fix = $Fix; Note = $Note; Optional = [bool]$Optional }
}

function Get-Checks {

    $out = @()

    # 1) SMB 服务端服务
    $svc = Get-Service -Name LanmanServer -ErrorAction SilentlyContinue
    if (-not $svc) {
        $out += New-Result '服务 LanmanServer（SMB 服务端）' $false '未安装' $null '系统组件缺失，需用 DISM 修复'
    } else {
        $mode = (Get-CimInstance Win32_Service -Filter "Name='LanmanServer'").StartMode
        $ok = ($svc.Status -eq 'Running') -and ($mode -eq 'Auto')
        $out += New-Result '服务 LanmanServer（SMB 服务端）' $ok "$mode / $($svc.Status)" {
            Set-Service -Name LanmanServer -StartupType Automatic
            Start-Service -Name LanmanServer
        }
    }

    # 2) SMB 客户端服务（可选：本机只当服务器时用不到）
    $svc2 = Get-Service -Name LanmanWorkstation -ErrorAction SilentlyContinue
    if (-not $svc2) {
        $out += New-Result '服务 LanmanWorkstation（SMB 客户端）' $false '未安装' $null -Optional
    } else {
        $mode2 = (Get-CimInstance Win32_Service -Filter "Name='LanmanWorkstation'").StartMode
        $ok2 = ($svc2.Status -eq 'Running') -and ($mode2 -eq 'Auto')
        $out += New-Result '服务 LanmanWorkstation（SMB 客户端）' $ok2 "$mode2 / $($svc2.Status)" {
            Set-Service -Name LanmanWorkstation -StartupType Automatic
            Start-Service -Name LanmanWorkstation
        } '只在"本机要访问别的共享/网络打印机"时需要；纯做服务器可以关掉' -Optional
    }

    # 3) 网卡绑定
    $adapters = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)
    $fixBindServer = {
        foreach ($a in (Get-NetAdapter -Physical)) {
            Enable-NetAdapterBinding -Name $a.Name -ComponentID 'ms_server' -ErrorAction SilentlyContinue
        }
    }
    $fixBindClient = {
        foreach ($a in (Get-NetAdapter -Physical)) {
            Enable-NetAdapterBinding -Name $a.Name -ComponentID 'ms_msclient' -ErrorAction SilentlyContinue
        }
    }
    $bindDefs = @(
        @{ Id = 'ms_server';   Name = '网卡绑定 ms_server（文件和打印机共享）'; Fix = $fixBindServer; Optional = $false; Note = $null },
        @{ Id = 'ms_msclient'; Name = '网卡绑定 ms_msclient（Microsoft 网络客户端）'; Fix = $fixBindClient; Optional = $true; Note = '只在"本机要访问别的共享/网络打印机"时需要；纯做服务器可以关掉' }
    )
    foreach ($def in $bindDefs) {
        $missing = @()
        $absent = @()
        foreach ($a in $adapters) {
            $b = Get-NetAdapterBinding -Name $a.Name -ComponentID $def.Id -AllBindings -ErrorAction SilentlyContinue
            if (-not $b) { $absent += $a.Name }
            elseif (-not $b.Enabled) { $missing += $a.Name }
        }
        if ($adapters.Count -eq 0) {
            $out += New-Result $def.Name $false '未找到物理网卡' $null $def.Note -Optional:$def.Optional
        } elseif ($missing.Count -gt 0) {
            $out += New-Result $def.Name $false ('未启用：' + ($missing -join ', ')) $def.Fix $def.Note -Optional:$def.Optional
        } elseif ($absent.Count -gt 0) {
            $out += New-Result $def.Name $false ('未安装：' + ($absent -join ', ')) $null '在网卡属性 -> 安装 -> 服务 里添加' -Optional:$def.Optional
        } else {
            $out += New-Result $def.Name $true ('全部 ' + $adapters.Count + ' 块网卡已启用') $null $def.Note -Optional:$def.Optional
        }
    }

    # 4) 防火墙：文件和打印机共享（只看当前生效的网络类别）
    $activeCats = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue |
                    Where-Object { ($adapters | ForEach-Object { $_.Name }) -contains $_.InterfaceAlias } |
                    ForEach-Object { "$($_.NetworkCategory)" })
    if ($activeCats.Count -eq 0) { $activeCats = @('Private') }

    $rules = @(Get-NetFirewallRule -ErrorAction SilentlyContinue |
               Where-Object { $_.Group -eq '@FirewallAPI.dll,-28502' })
    if ($rules.Count -eq 0) {
        $out += New-Result '防火墙 文件和打印机共享' $false '未找到规则组' $null
    } else {
        $applicable = @($rules | Where-Object {
            $p = "$($_.Profile)"
            if ($p -eq 'Any') { $true }
            else {
                $hit = $false
                foreach ($c in $activeCats) { if ($p -like "*$c*") { $hit = $true } }
                $hit
            }
        })
        $off = @($applicable | Where-Object { $_.Enabled -eq 'False' })
        $ok4 = ($off.Count -eq 0)
        $out += New-Result '防火墙 文件和打印机共享' $ok4 ("当前配置档 $($applicable.Count) 条规则，未启用 $($off.Count) 条") {
            $cats = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue |
                      Where-Object { ($adapters | ForEach-Object { $_.Name }) -contains $_.InterfaceAlias } |
                      ForEach-Object { "$($_.NetworkCategory)" })
            if ($cats.Count -eq 0) { $cats = @('Private') }
            Get-NetFirewallRule | Where-Object {
                $rule = $_
                if ($rule.Group -ne '@FirewallAPI.dll,-28502') { return $false }
                if ("$($rule.Profile)" -eq 'Any') { return $true }
                foreach ($c in $cats) {
                    if ("$($rule.Profile)" -like "*$c*") { return $true }
                }
                return $false
            } | Enable-NetFirewallRule
        }
    }

    # 5) 网络位置（只看物理网卡，VPN/TUN 虚拟网卡不算）
    $physNames = @($adapters | ForEach-Object { $_.Name })
    $profiles = @(Get-NetConnectionProfile -ErrorAction SilentlyContinue |
                  Where-Object { $physNames -contains $_.InterfaceAlias -and $_.IPv4Connectivity -ne 'Disconnected' })
    if ($profiles.Count -eq 0) {
        $out += New-Result '网络位置（专用/公用）' $false '物理网卡未连接网络' $null
    } else {
        $pub = @($profiles | Where-Object { $_.NetworkCategory -eq 'Public' })
        $ok5 = ($pub.Count -eq 0)
        if ($ok5) {
            $detail5 = '专用'
        } else {
            $detail5 = '公用：' + (($pub | ForEach-Object { $_.InterfaceAlias }) -join ', ')
        }
        $out += New-Result '网络位置（专用/公用）' $ok5 $detail5 {
            $phys = @(Get-NetAdapter -Physical | ForEach-Object { $_.Name })
            Get-NetConnectionProfile |
                Where-Object { $phys -contains $_.InterfaceAlias } |
                Set-NetConnectionProfile -NetworkCategory Private
        }
    }

    # 6) SMB2/3 协议
    $cfg = Get-SmbServerConfiguration -ErrorAction SilentlyContinue
    if (-not $cfg) {
        $out += New-Result 'SMB2/3 协议' $false '无法读取服务端配置' $null
    } else {
        $out += New-Result 'SMB2/3 协议' ([bool]$cfg.EnableSMB2Protocol) "EnableSMB2Protocol = $($cfg.EnableSMB2Protocol)" {
            Set-SmbServerConfiguration -EnableSMB2Protocol $true -Force
        }
    }

    return $out
}

function Show-Checks {
    param($Checks)
    $i = 0
    foreach ($c in $Checks) {
        $i++
        $label = ('  [' + $i + '/' + $Checks.Count + '] ' + $c.Name).PadRight(52)
        if ($c.Optional) {
            # 可选项恒定显示 [ 可选 ]，不参与通过/未通过判定
            Write-Host ($label + '[ 可选 ] ') -ForegroundColor DarkCyan -NoNewline
            if ($c.Ok) {
                Write-Host $c.Detail -ForegroundColor DarkGray
            } else {
                Write-Host ($c.Detail + '（未启用）') -ForegroundColor DarkGray
            }
            if ($c.Note) { Write-Host ('          ' + $c.Note) -ForegroundColor DarkGray }
        } elseif ($c.Ok) {
            Write-Host ($label + '[ 通过 ] ') -ForegroundColor Green -NoNewline
            Write-Host $c.Detail -ForegroundColor DarkGray
        } else {
            Write-Host ($label + '[未通过] ') -ForegroundColor Red -NoNewline
            Write-Host $c.Detail -ForegroundColor Yellow
            if ($c.Note) { Write-Host ('          ' + $c.Note) -ForegroundColor DarkYellow }
        }
    }
}

# ---------------- 标题 ----------------
Write-Host ''
Write-Host '================================================================' -ForegroundColor Gray
Write-Host '  SMB 服务器启用环节检查与修复' -ForegroundColor White
Write-Host '  (LanmanServer / 网卡绑定 / 防火墙 / 网络位置 / SMB2)' -ForegroundColor Gray
Write-Host '================================================================' -ForegroundColor Gray
Write-Host '[OK] 管理员权限已就绪。' -ForegroundColor Green

# ---------------- 1) 检查 ----------------
Write-Host ''
Write-Host '[检查] 正在逐项确认 ...' -ForegroundColor Cyan
$checks = @(Get-Checks)
Show-Checks $checks

# ---------------- 2) 询问并修复 ----------------
$failed = @($checks | Where-Object { -not $_.Ok -and -not $_.Optional })
$fixable = @($failed | Where-Object { $_.Fix -ne $null })
$changed = 0

Write-Host ''
if ($failed.Count -eq 0) {
    Write-Host '[修复] 所有检查项均已通过，无需改动。' -ForegroundColor Green
} elseif ($fixable.Count -eq 0) {
    Write-Host ('[修复] 有 ' + $failed.Count + ' 项未通过，但都无法自动修复，请按上面的提示手动处理。') -ForegroundColor Yellow
} else {
    Write-Host ('[修复] 有 ' + $failed.Count + ' 项未通过，其中 ' + $fixable.Count + ' 项可以自动启用。') -ForegroundColor Yellow
    foreach ($f in $fixable) {
        Write-Host ''
        Write-Host ('  >> ' + $f.Name + '    ' + $f.Detail) -ForegroundColor Yellow
        if ($Yes) {
            $ans = 'Y'
            Write-Host '     已按 -Yes 参数自动确认。' -ForegroundColor DarkGray
        } else {
            Write-Host '     是否现在启用？输入 Y 回车确认，其它任意键跳过： ' -NoNewline -ForegroundColor Yellow
            $ans = Read-Host
        }
        if ($ans -eq 'Y' -or $ans -eq 'y') {
            try {
                & $f.Fix | Out-Null
                $changed++
                Write-Host '     [完成] 已执行启用。' -ForegroundColor Green
            } catch {
                Write-Host '     [失败] ' -ForegroundColor Red -NoNewline
                Write-Host $_.Exception.Message -ForegroundColor DarkRed
            }
        } else {
            Write-Host '     > 已跳过，未做任何修改。' -ForegroundColor DarkGray
        }
    }
}

# ---------------- 3) 复验（只有真的改动过才重查） ----------------
if ($changed -gt 0) {
    Write-Host ''
    Write-Host ('[复验] 已改动 ' + $changed + ' 项，重新检查 ...') -ForegroundColor Cyan
    $after = @(Get-Checks)
    Show-Checks $after
} else {
    $after = $checks
}

# ---------------- 4) 端口连通性 ----------------
Write-Host ''
Write-Host '[端口] 本机 445 连通性：' -ForegroundColor Cyan
$targets = @()
$targets += (Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
             Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' } |
             Sort-Object IPAddress |
             ForEach-Object { $_.IPAddress })
$targets += '127.0.0.1'

$portOk = $true
foreach ($ip in $targets) {
    $ok = Test-NetConnection -ComputerName $ip -Port 445 -InformationLevel Quiet -WarningAction SilentlyContinue
    if ($ok) {
        Write-Host ('      ' + $ip.PadRight(18) + ':445  ->  可达') -ForegroundColor Green
    } else {
        Write-Host ('      ' + $ip.PadRight(18) + ':445  ->  不可达') -ForegroundColor Red
        $portOk = $false
    }
}

# ---------------- 5) 仅提示项 ----------------
Write-Host ''
Write-Host '[提示] 以下项目不影响"能否连上"，只影响"怎么连"：' -ForegroundColor DarkCyan

$shares = @(Get-SmbShare -ErrorAction SilentlyContinue | Where-Object { $_.Special -eq $false })
if ($shares.Count -eq 0) {
    Write-Host '  - 尚无自定义共享：右键盘符或文件夹 -> 属性 -> 共享 -> 高级共享 -> 勾选"共享此文件夹"' -ForegroundColor DarkGray
} else {
    Write-Host ('  - 现有共享 ' + $shares.Count + ' 个：' + (($shares | ForEach-Object { $_.Name }) -join ', ')) -ForegroundColor DarkGray
}

$anon = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Lsa' -Name 'RestrictAnonymous' -ErrorAction SilentlyContinue).RestrictAnonymous
if ($anon -eq 1) {
    Write-Host '  - 已禁止匿名枚举共享：必须用有密码的账户连接，匿名/来宾访问不可用' -ForegroundColor DarkGray
}

$smbCfg = Get-SmbServerConfiguration -ErrorAction SilentlyContinue
if ($smbCfg) {
    if ($smbCfg.EnableSMB1Protocol) {
        Write-Host '  - SMB1 处于启用状态：兼容老设备，但存在安全风险，建议关闭' -ForegroundColor DarkGray
    } else {
        Write-Host '  - SMB1 未启用：只走 SMB2/3，极老的 NAS 或 XP 时代设备连不上' -ForegroundColor DarkGray
    }
    if ($smbCfg.RejectUnencryptedAccess) {
        Write-Host '  - 拒绝未加密访问：老客户端/手机可能连不上，可按需关闭' -ForegroundColor DarkGray
    }
}

# ---------------- 结论 ----------------
$allOk = ($after | Where-Object { -not $_.Ok -and -not $_.Optional }).Count -eq 0
Write-Host ''
Write-Host '================================================================' -ForegroundColor Gray
if ($allOk -and $portOk) {
    Write-Host '  结果：所有环节均已通过，445 端口可达。' -ForegroundColor Green
    Write-Host '        其他设备可用 \\<本机IP> 或 smb://<本机IP> 访问。' -ForegroundColor Green
} else {
    Write-Host '  结果：仍有环节未通过，请按上面的红/黄色提示处理。' -ForegroundColor Yellow
    Write-Host '        常见剩余原因：第三方杀软拦截、路由器 AP 隔离、共享权限未配置。' -ForegroundColor Yellow
}
Write-Host '================================================================' -ForegroundColor Gray
Write-Host ''

Read-Host '按回车键退出'
