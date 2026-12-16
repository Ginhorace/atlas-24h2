# ================================================================
#  Playbook 改动核对（三合一，只读）
#
#  用途：为重构 atlas-24h2/src/playbook 提供三件事
#    1. 快照   —— 安装前后各拍一次系统状态，用于对照与回滚
#    2. 清单   —— 静态扫描 playbook，列出所有会改动 Windows 的语句
#    3. 比对   —— 清单 + 前后快照 → 三方差异（哪些生效、哪些没生效、
#                 哪些改了却没声明）
#
#  产物（只有 3 个 csv，不生成任何 md）：
#    改动核对\改动清单.csv                 -b 生成
#    改动核对\快照-<标记>-<时间>.csv        每次快照一个文件
#    改动核对\比对结果.csv                 -c 生成
#    改动核对\AME日志-<标记>-<时间>.txt     快照时自动从 AME 日志目录复制
#    改动核对\忽略规则.txt                  -b 自动生成，可手工编辑
#    after 快照生成后，「改动核对」目录会自动归档为「本轮核对-<时间>」
#
#  忽略规则.txt 的作用：
#    只作用于比对阶段「未声明-新增 / 未声明-已变化」这两类行。
#    Settings Domains 的 Apply 已用 AST 静态展开常量/foreach/ForEach-Object 与
#    Registry:: 路径；忽略规则只兜底命令脚本批量写入（如 SvcHostSplitDisable）、
#    运行期动态值（Mitigation*）与每用户服务实例键。
#    每行一个子串，命中「目标」即跳过；以 re: 开头按正则匹配；# 开头为注释。
#    该文件不随 -b 重新生成，编辑后长期有效。
#
#  用法：
#    双击                      = 生成快照（第一次自动记 before，第二次记 after）
#    ... -b                    = 生成改动清单
#    ... -c                    = 比对（自动取最新的 before / after）
#    ... -c -f <before.csv> -t <after.csv>   = 指定两份快照比对
#
#  参数简写对照：
#    -b  -BuildList  生成改动清单
#    -c  -Compare    比对
#    -g  -Tag        快照标记（before / after / 自定义；不给则自动判断）
#    -f  -From       before 快照文件（.csv，-c 用）
#    -t  -To         after  快照文件（.csv，-c 用）
#    -l  -Logs       AME 日志目录或 Output.txt（-c 用）。不指定时优先用
#                    快照时自动复制到输出目录的 AME日志-<快照后缀>.txt，
#                    没有再回退到 C:\ProgramData\AME\Logs 的最新一份
#    -r  -Root       playbook 根目录（默认 ..\src\playbook）
#    -o  -OutDir     输出根目录（默认 脚本目录\改动核对）
#    -n  -NoPause    结束不暂停
#
#  注意：默认快照只采清单目标 + 关注子树，单次约 1~2 MB；
#        需要完整注册表时请自行 reg export。建议配合 VM 快照反复使用。
# ================================================================

param(
    [Alias('b')] [switch] $BuildList,
    [Alias('c')] [switch] $Compare,
    [Alias('g')] [string] $Tag,
    [Alias('f')] [string] $From,
    [Alias('t')] [string] $To,
    [Alias('l')] [string] $Logs,
    [Alias('r')] [string] $Root,
    [Alias('o')] [string] $OutDir,
    [Alias('n')] [switch] $NoPause
)

$ErrorActionPreference = 'Stop'

if (-not $Root)   { $Root = Join-Path $PSScriptRoot '..\src\playbook' }
if (-not $OutDir) { $OutDir = Join-Path $PSScriptRoot '改动核对' }
if (-not (Test-Path $OutDir)) { New-Item -ItemType Directory -Path $OutDir -Force | Out-Null }

$listCsv = Join-Path $OutDir '改动清单.csv'
$cmpCsv  = Join-Path $OutDir '比对结果.csv'

# ================================================================
#  公共工具
# ================================================================

function Read-Lines {
    param([string] $Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        return [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::Unicode)
    }
    if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        return [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::UTF8)
    }
    try {
        $strict = New-Object System.Text.UTF8Encoding($false, $true)
        $text = [System.IO.File]::ReadAllText($Path, $strict)
        return ($text -split "`r?`n")
    } catch {
        return [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::Default)
    }
}

function Get-Indent {
    param([string] $Line)
    if ($null -eq $Line) { return 0 }
    return ($Line.Length - $Line.TrimStart().Length)
}

function Unquote {
    param([string] $Text)
    if ($null -eq $Text) { return '' }
    $t = $Text.Trim()
    if ($t.Length -ge 2) {
        $c0 = $t[0]
        $c1 = $t[$t.Length - 1]
        if (($c0 -eq "'" -and $c1 -eq "'") -or ($c0 -eq '"' -and $c1 -eq '"')) {
            return $t.Substring(1, $t.Length - 2)
        }
    }
    return $t
}

function Split-TopLevel {
    param([string] $Text, [char] $Sep = ',')
    $out = New-Object System.Collections.ArrayList
    $sb = New-Object System.Text.StringBuilder
    $quote = [char]0
    foreach ($ch in $Text.ToCharArray()) {
        if ($quote -ne [char]0) {
            if ($ch -eq $quote) { $quote = [char]0 }
            [void]$sb.Append($ch)
        } elseif ($ch -eq "'" -or $ch -eq '"') {
            $quote = $ch
            [void]$sb.Append($ch)
        } elseif ($ch -eq $Sep) {
            [void]$out.Add($sb.ToString())
            [void]$sb.Clear()
        } else {
            [void]$sb.Append($ch)
        }
    }
    [void]$out.Add($sb.ToString())
    return $out
}

function Remove-InlineComment {
    param([string] $Text)
    if ($null -eq $Text) { return '' }
    $quote = [char]0
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $c = $Text[$i]
        if ($quote -ne [char]0) {
            if ($c -eq $quote) { $quote = [char]0 }
            continue
        }
        if ($c -eq "'" -or $c -eq '"') { $quote = $c; continue }
        if ($c -eq '#' -and $i -gt 0 -and ($Text[$i - 1] -eq ' ' -or $Text[$i - 1] -eq "`t")) {
            return $Text.Substring(0, $i).TrimEnd()
        }
    }
    return $Text
}

function ConvertFrom-FlowMap {
    param([string] $Text)
    $map = @{}
    $t = $Text.Trim()
    if ($t.StartsWith('{')) { $t = $t.Substring(1) }
    if ($t.EndsWith('}'))   { $t = $t.Substring(0, $t.Length - 1) }
    foreach ($part in (Split-TopLevel -Text $t -Sep ',')) {
        $p = $part.Trim()
        if ($p -eq '') { continue }
        $idx = $p.IndexOf(':')
        if ($idx -lt 0) { continue }
        $map[$p.Substring(0, $idx).Trim()] = (Unquote $p.Substring($idx + 1).Trim())
    }
    return $map
}

function Get-Hive {
    param([string] $RegPath)
    if ([string]::IsNullOrWhiteSpace($RegPath)) { return '' }
    $p = ConvertTo-RegKey $RegPath
    if ($p -match '^HKLM\\') { return 'HKLM' }
    if ($p -match '^HKCU\\') { return 'HKCU(默认全用户)' }
    if ($p -match '^HKU\\')  { return 'HKU(按SID)' }
    if ($p -match '^HKCR\\') { return 'HKCR' }
    return ''
}

function Get-Gate {
    param($Params)
    $g = New-Object System.Collections.ArrayList
    foreach ($k in @('option', 'options', 'builds', 'iso', 'oobe', 'cpuArch', 'onUpgrade', 'onUpgradeVersions', 'previousOption')) {
        if ($Params.ContainsKey($k) -and "$($Params[$k])" -ne '') {
            [void]$g.Add(('{0}={1}' -f $k, $Params[$k]))
        }
    }
    return ($g -join '; ')
}

function New-Row {
    param(
        [string] $File, [int] $Line, [string] $Source, [string] $Action,
        [string] $ObjType, [string] $Target, [string] $Oper, [string] $Data,
        [string] $Type, [string] $Scope, [string] $Gate, [string] $Resolvable,
        [string] $Class, [string] $Note, [string] $Raw
    )
    return [pscustomobject]@{
        '文件'     = $File
        '行号'     = $Line
        '来源'     = $Source
        '动作'     = $Action
        '对象类型' = $ObjType
        '目标'     = $Target
        '操作'     = $Oper
        '新值'     = $Data
        '类型'     = $Type
        '作用域'   = $Scope
        '门控'     = $Gate
        '可解析'   = $Resolvable
        '分类'     = $Class
        '备注'     = $Note
        '原始行'   = $Raw
    }
}

# ================================================================
#  模式一：生成改动清单
# ================================================================

function Get-YamlActionRow {
    param($Action, $Params, [string] $File, [int] $Line, [string] $Raw)

    $objType = ''
    $target  = ''
    $oper    = ''
    $data    = ''
    $type    = ''
    $scope   = ''
    $class   = ''
    $note    = ''

    if ($Action -eq 'registryValue') {
        $objType = '值'
        $rpath   = ConvertTo-RegKey "$($Params['path'])"
        $target  = "$rpath\$($Params['value'])"
        if ($Params.ContainsKey('operation')) { $oper = $Params['operation'] } else { $oper = 'add' }
        $data  = "$($Params['data'])"
        $type  = "$($Params['type'])"
        $scope = Get-Hive $rpath
        $class = '直接修改'
    }
    elseif ($Action -eq 'registryKey') {
        $objType = '键'
        $rpath   = ConvertTo-RegKey "$($Params['path'])"
        $target  = "$rpath"
        if ($Params.ContainsKey('operation')) { $oper = $Params['operation'] } else { $oper = 'delete' }
        $scope = Get-Hive $rpath
        $class = '直接修改'
    }
    elseif ($Action -eq 'service') {
        $objType = '服务'
        $target  = "$($Params['name'])"
        if ($Params.ContainsKey('operation')) { $oper = $Params['operation'] } else { $oper = 'delete' }
        if ($Params.ContainsKey('startup')) { $data = "startup=$($Params['startup'])" }
        $scope = '服务/驱动'
        if ($Params.ContainsKey('device') -and "$($Params['device'])" -eq 'true') { $scope = '驱动' }
        $class = '直接修改'
    }
    elseif ($Action -eq 'scheduledTask') {
        $objType = '任务'
        $target  = "$($Params['path'])"
        if ($Params.ContainsKey('operation')) { $oper = $Params['operation'] } else { $oper = 'delete' }
        $scope = '计划任务'
        $class = '直接修改'
    }
    elseif ($Action -eq 'appx') {
        $objType = 'AppX'
        $target  = "$($Params['name'])"
        if ($Params.ContainsKey('operation')) { $oper = $Params['operation'] } else { $oper = 'remove' }
        $scope = 'AppX'
        $class = '直接修改'
    }
    elseif ($Action -eq 'taskKill') {
        $objType = '进程'
        $target  = "$($Params['name'])"
        $oper    = 'kill'
        $scope   = '进程'
        $class   = '间接修改'
        $note    = '结束进程，通常为后续改注册表铺路'
    }
    elseif ($Action -eq 'file') {
        $objType = '文件'
        $target  = "$($Params['path'])"
        $oper    = 'delete'
        $scope   = '文件系统'
        $class   = '直接修改'
    }
    elseif ($Action -eq 'run') {
        $objType = '命令'
        $target  = "$($Params['exe']) $($Params['args'])".Trim()
        $oper    = 'run'
        $scope   = '外部程序'
        $class   = '间接修改'
        $note    = '需下钻被调程序'
    }
    elseif ($Action -eq 'cmd' -or $Action -eq 'powerShell') {
        $objType = '命令'
        $target  = "$($Params['command'])"
        $oper    = $Action
        $scope   = '脚本/命令'
        $class   = '间接修改'
        if ($target -match '^\s*reg\s+(load|unload)' -or
            $target -match 'Copy-Item' -or
            $target -match 'Remove-Item.*Atlas(Desktop|Modules)' -or
            $target -match 'Delete_AtlasOS_Folders' -or
            $target -match 'Disable_Notifications') {
            $class = '辅助'
        }
    }
    elseif ($Action -eq 'task') {
        $objType = '编排'
        $target  = "$($Params['path'])"
        $oper    = 'task'
        $scope   = '编排'
        $class   = '编排'
    }
    elseif ($Action -eq 'writeStatus' -or $Action -eq 'status') {
        $objType = 'UI'
        $target  = "$($Params['status'])"
        $oper    = 'status'
        $scope   = 'UI'
        $class   = 'UI'
    }
    else {
        $objType = '未知'
        $oper    = $Action
        $class   = '未分类'
        $note    = '未知动作，需人工确认'
    }

    if ($target -match 'AtlasOS\\Services') { $class = '状态库' }
    if ($target.Length -gt 200) { $target = $target.Substring(0, 200) + '...' }

    $resolvable = '是'
    if ($target -match '\$' -or $data -match '\$') { $resolvable = '部分' }

    $gate = Get-Gate $Params
    if ($class -eq '状态库') {
        if ($note) { $note = $note + '；AtlasOS 状态登记，非优化效果' }
        else       { $note = 'AtlasOS 状态登记，非优化效果' }
    }

    return New-Row -File $File -Line $Line -Source 'yml' -Action "!$Action" -ObjType $objType `
        -Target $target -Oper $oper -Data $data -Type $type -Scope $scope `
        -Gate $gate -Resolvable $resolvable -Class $class -Note $note -Raw $Raw
}

function Get-YamlRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $lines = Read-Lines -Path $Path
    $i = 0

    while ($i -lt $lines.Count) {
        $line = $lines[$i]
        $trim = $line.Trim()
        if ($trim -eq '' -or $trim.StartsWith('#')) { $i++; continue }

        $m = [regex]::Match($line, '^\s*-\s*!([A-Za-z][A-Za-z0-9]*)\s*:?\s*(.*)$')
        if (-not $m.Success) { $i++; continue }

        $action = $m.Groups[1].Value
        $rest   = Remove-InlineComment ($m.Groups[2].Value.Trim())
        $lineNo = $i + 1
        $baseIndent = Get-Indent -Line $line
        $params = @{}
        $rawText = $trim

        if ($rest.StartsWith('{')) {
            $params = ConvertFrom-FlowMap -Text $rest
            $i++
        } else {
            $i++
            while ($i -lt $lines.Count) {
                $l  = $lines[$i]
                $lt = $l.Trim()

                if ($lt -eq '') {
                    $j = $i + 1
                    while ($j -lt $lines.Count -and $lines[$j].Trim() -eq '') { $j++ }
                    if ($j -ge $lines.Count) { break }
                    if ((Get-Indent -Line $lines[$j]) -le $baseIndent) { break }
                    $i++
                    continue
                }
                if ((Get-Indent -Line $l) -le $baseIndent) { break }
                if ($lt.StartsWith('#')) { $i++; continue }

                $mm = [regex]::Match($lt, '^([A-Za-z][A-Za-z0-9_]*)\s*:\s*(.*)$')
                if (-not $mm.Success) { $i++; continue }

                $key = $mm.Groups[1].Value
                $val = $mm.Groups[2].Value.Trim()

                if ($val -match '^[|>][-+]?$') {
                    $blockIndent = Get-Indent -Line $l
                    $i++
                    $buf = New-Object System.Collections.ArrayList
                    while ($i -lt $lines.Count) {
                        $bl = $lines[$i]
                        if ($bl.Trim() -ne '') {
                            if ((Get-Indent -Line $bl) -le $blockIndent) { break }
                        } else {
                            $j = $i + 1
                            while ($j -lt $lines.Count -and $lines[$j].Trim() -eq '') { $j++ }
                            if ($j -ge $lines.Count) { break }
                            if ((Get-Indent -Line $lines[$j]) -le $blockIndent) { break }
                        }
                        [void]$buf.Add($bl.Trim())
                        $i++
                    }
                    $params[$key] = (($buf -join ' ').Trim())
                } else {
                    $params[$key] = Unquote (Remove-InlineComment $val)
                    $i++
                }
            }
        }

        [void]$rows.Add((Get-YamlActionRow -Action $action -Params $params -File $RelFile -Line $lineNo -Raw $rawText))
    }

    return $rows
}

$script:SysEnv = @{
    'windir'             = 'C:\Windows'
    'SystemRoot'         = 'C:\Windows'
    'SystemDrive'        = 'C:'
    'ProgramFiles'       = 'C:\Program Files'
    'ProgramFiles(x86)'  = 'C:\Program Files (x86)'
    'ProgramData'        = 'C:\ProgramData'
    'CommonProgramFiles' = 'C:\Program Files\Common Files'
    'System32'           = 'C:\Windows\System32'
}

function Expand-CmdText {
    param([string] $Text, $VarTable, [string] $SelfPath)

    $unres = New-Object System.Collections.ArrayList
    $out = $Text

    $out = $out.Replace('%~f0',  $SelfPath)
    $out = $out.Replace('%~dp0', ((Split-Path -Parent $SelfPath) + '\'))

    $rx = [regex]'%([A-Za-z_][A-Za-z0-9_()]*)%'
    $sb = New-Object System.Text.StringBuilder
    $pos = 0
    while ($true) {
        $mm = $rx.Match($out, $pos)
        if (-not $mm.Success) { break }
        [void]$sb.Append($out.Substring($pos, $mm.Index - $pos))
        $name = $mm.Groups[1].Value
        $rep = $null
        if ($script:SysEnv.ContainsKey($name)) {
            $rep = $script:SysEnv[$name]
        } elseif ($VarTable.ContainsKey($name)) {
            $v = [string]$VarTable[$name]
            if ($v -notmatch '%' -and $v -notmatch '~') { $rep = $v }
        }
        if ($null -ne $rep) {
            [void]$sb.Append($rep)
        } else {
            [void]$sb.Append($mm.Value)
            [void]$unres.Add($name)
        }
        $pos = $mm.Index + $mm.Length
    }
    [void]$sb.Append($out.Substring($pos))
    $out = $sb.ToString()

    # %%1 是 for 循环的参数（多出现在 /d 数据里），不影响路径可解析性
    $out = [regex]::Replace($out, '%%[0-9]', '<ARG>')

    $partial = $false
    if ($out -match '%~[0-9]') {
        $out = [regex]::Replace($out, '%~[0-9]', '<SID>')
        $partial = $true
    }

    $reason = ''
    if ($out -match '%%') { $reason = '循环变量' }
    elseif ($unres.Count -gt 0) { $reason = '变量:' + (($unres | Select-Object -Unique) -join '/') }
    elseif ($partial) { $reason = '按用户展开' }

    return [pscustomobject]@{ Text = $out; Reason = $reason }
}

function Clean-CmdTail {
    param([string] $Text)
    $t = $Text
    $t = $t -replace '\s*[12]?>>?\s*[Nn][Uu][Ll].*$', ''
    $t = $t -replace '\s*2>&1.*$', ''
    return $t.Trim()
}

function Get-CmdRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $lines = Read-Lines -Path $Path
    $selfPath = '<playbook>\' + ($RelFile -replace '/', '\')
    $isDefaultCmd = ($RelFile -match '\(default\)\.cmd$')

    $varTable = @{}
    foreach ($l in $lines) {
        $sm = [regex]::Match($l, '^\s*set\s+"([A-Za-z_][A-Za-z0-9_]*)=(.*)"\s*$')
        if (-not $sm.Success) {
            $sm = [regex]::Match($l, '^\s*set\s+([A-Za-z_][A-Za-z0-9_]*)=(.*)$')
        }
        if ($sm.Success) { $varTable[$sm.Groups[1].Value] = $sm.Groups[2].Value }
    }

    foreach ($k in @($varTable.Keys)) {
        $v = [string]$varTable[$k]
        $v = $v.Replace('%~f0',  $selfPath)
        $v = $v.Replace('%~dp0', ((Split-Path -Parent $selfPath) + '\'))
        $varTable[$k] = $v
    }

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $rawLine = $lines[$i]
        $t = $rawLine.Trim()
        if ($t -eq '') { continue }
        if ($t.StartsWith('::') -or $t.StartsWith(':') -or $t -match '^rem(\s|$)') { continue }
        if ($t -match '^@?echo') { continue }

        $clean = Clean-CmdTail -Text $t
        if ($clean -eq '') { continue }

        $exp = Expand-CmdText -Text $clean -VarTable $varTable -SelfPath $selfPath
        $txt = $exp.Text
        $resolvable = '是'
        $note = ''
        if ($exp.Reason -eq '按用户展开') {
            $resolvable = '部分'
            $note = '按用户展开'
        } elseif ($exp.Reason -ne '') {
            $resolvable = '否'
            $note = '未解析:' + $exp.Reason
        }

        $action = ''
        $objType = ''
        $target = ''
        $oper   = ''
        $data   = ''
        $type   = ''
        $scope  = ''
        $class  = '直接修改'

        $rm = [regex]::Match($txt, '^reg\s+(add|delete|import)\s+(.*)$')
        if ($rm.Success) {
            $sub = $rm.Groups[1].Value
            $body = $rm.Groups[2].Value

            if ($sub -eq 'import') {
                $action  = 'reg import'
                $objType = '文件'
                $target  = Unquote $body
                $oper    = 'import'
                $scope   = '注册表文件'
                $note    = '内容见对应 .reg 行'
            } else {
                $km = [regex]::Match($body, '^(?:"([^"]+)"|(\S+))')
                if ($km.Success) {
                    if ($km.Groups[1].Success) { $key = $km.Groups[1].Value } else { $key = $km.Groups[2].Value }
                } else { $key = $body }

                $vm  = [regex]::Match($body, '\s/v\s+(?:"([^"]*)"|(\S+))')
                $vve = [regex]::IsMatch($body, '\s/ve\b')
                $tm  = [regex]::Match($body, '\s/t\s+(\S+)')
                $dm  = [regex]::Match($body, '\s/d\s+(?:"([^"]*)"|(\S+))')

                $valName = ''
                if ($vve) { $valName = '(默认)' }
                elseif ($vm.Success) {
                    if ($vm.Groups[1].Success) { $valName = $vm.Groups[1].Value } else { $valName = $vm.Groups[2].Value }
                }

                $action = "reg $sub"
                $oper   = $sub
                if ($valName -ne '') {
                    $objType = '值'
                    $target = "$key\$valName"
                } else {
                    $objType = '键'
                    $target = $key
                }
                if ($tm.Success) { $type = $tm.Groups[1].Value }
                if ($dm.Success) {
                    if ($dm.Groups[1].Success) { $data = $dm.Groups[1].Value } else { $data = $dm.Groups[2].Value }
                }
                $scope = Get-Hive $key
            }
        }

        if (-not $action) {
            $sm2 = [regex]::Match($txt, '^sc\s+(config|start|stop|delete|query)\s+(?:"([^"]+)"|(\S+))\s*(.*)$')
            if ($sm2.Success) {
                $sub = $sm2.Groups[1].Value
                if ($sub -eq 'query') { continue }
                if ($sm2.Groups[2].Success) { $svc = $sm2.Groups[2].Value } else { $svc = $sm2.Groups[3].Value }
                $action  = "sc $sub"
                $objType = '服务'
                $target  = $svc
                $oper    = $sub
                $scope   = '服务/驱动'
                if ($sub -eq 'config') { $data = $sm2.Groups[4].Value.Trim() }
            }
        }

        if (-not $action) {
            $tm2 = [regex]::Match($txt, '^schtasks\s+(.*)$')
            if ($tm2.Success) {
                $body = $tm2.Groups[1].Value
                if ($body -match '/query') { continue }
                $tn = [regex]::Match($body, '/tn\s+(?:"([^"]+)"|(\S+))')
                if ($tn.Success) {
                    if ($tn.Groups[1].Success) { $target = $tn.Groups[1].Value } else { $target = $tn.Groups[2].Value }
                } else { $target = $body }
                $action  = 'schtasks'
                $objType = '任务'
                if ($body -match '/create') { $oper = 'create' }
                elseif ($body -match '/change') { $oper = 'change' }
                elseif ($body -match '/delete') { $oper = 'delete' }
                else { $oper = 'other' }
                if ($body -match '/disable') { $data = 'disable' }
                if ($body -match '/enable')  { $data = 'enable' }
                $scope = '计划任务'
            }
        }

        if (-not $action) {
            $tm3 = [regex]::Match($txt, '^(bcdedit|powercfg|netsh|dism|fsutil|wevtutil|takeown|icacls|reagentc|lodctr|winmgmt)\b\s*(.*)$')
            if ($tm3.Success) {
                $tool    = $tm3.Groups[1].Value
                $action  = $tool
                $objType = '命令'
                $target  = $tm3.Groups[2].Value
                $oper    = 'run'
                $scope   = '系统工具'
                if ($tool -eq 'bcdedit')  { $scope = '启动配置'; $objType = '启动' }
                if ($tool -eq 'powercfg') { $scope = '电源';     $objType = '电源' }
                if ($tool -eq 'netsh')    { $scope = '网络/防火墙'; $objType = '网络' }
                if ($tool -eq 'dism')     { $scope = '组件/特性'; $objType = '组件' }
                if ($tool -eq 'wevtutil') { $scope = '事件日志';  $objType = '日志' }
                if ($tool -eq 'fsutil')   { $scope = '文件系统';  $objType = '文件系统' }
            }
        }

        if (-not $action) {
            $cm = [regex]::Match($txt, '^call\s+(?:"([^"]+)"|(\S+))\s*(.*)$')
            if ($cm.Success) {
                if ($cm.Groups[1].Success) { $called = $cm.Groups[1].Value } else { $called = $cm.Groups[2].Value }
                $args2 = $cm.Groups[3].Value
                if ($called -match 'Set_Svc\.cmd') {
                    $sm3 = [regex]::Match($args2, '^(?:"([^"]+)"|(\S+))\s+([0-4])\s*$')
                    if ($sm3.Success) {
                        if ($sm3.Groups[1].Success) { $svc = $sm3.Groups[1].Value } else { $svc = $sm3.Groups[2].Value }
                        $action  = 'Set_Svc'
                        $objType = '服务'
                        $target  = $svc
                        $oper    = 'startup'
                        $data    = $sm3.Groups[3].Value
                        $scope   = '服务/驱动'
                        $note    = (($note + '；Set_Svc.cmd 直写 Services\*\Start').TrimStart([char]'；'))
                    }
                }
                elseif ($called -match 'Settings_Pages\.cmd') {
                    $pm = [regex]::Match($args2, '/(hide|unhide)\s+(\S+)')
                    if ($pm.Success) {
                        $action  = 'Settings_Pages'
                        $objType = '值'
                        $target  = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\Explorer\SettingsPageVisibility'
                        $oper    = $pm.Groups[1].Value
                        $data    = $pm.Groups[2].Value
                        $scope   = 'HKLM'
                        $note    = (($note + '；设置页显隐（分号串）').TrimStart([char]'；'))
                    }
                }
                elseif ($called -match 'Toggle_Dev\.cmd') {
                    $action  = 'Toggle_Dev'
                    $objType = '设备'
                    $target  = $args2
                    $oper    = 'device'
                    $scope   = '设备'
                    $note    = (($note + '；PnP 设备启停').TrimStart([char]'；'))
                }
            }
        }

        if (-not $action) { continue }

        if ($target -match 'AtlasOS\\Services') { $class = '状态库' }
        if ($isDefaultCmd -and $class -ne '状态库') {
            if ($note) { $note = $note + '；由 Set_Defaults.ps1 以 /silent /noAction 调用' }
            else       { $note = '由 Set_Defaults.ps1 以 /silent /noAction 调用' }
        }
        if ($t -match '/noAction') {
            if ($note) { $note = $note + '；本行受 /noAction 门控' }
            else       { $note = '本行受 /noAction 门控' }
        }

        [void]$rows.Add((New-Row -File $RelFile -Line ($i + 1) -Source 'cmd' -Action $action -ObjType $objType `
            -Target $target -Oper $oper -Data $data -Type $type -Scope $scope `
            -Gate '' -Resolvable $resolvable -Class $class -Note $note -Raw $clean))
    }

    return $rows
}

$script:PsVerbs = 'Set-AtlasRegistryValue|Set-ItemProperty|New-ItemProperty|Remove-ItemProperty|Rename-ItemProperty|New-Item|Remove-Item|Set-Service|Stop-Service|Start-Service|Set-CimInstance|Disable-PnpDevice|Enable-PnpDevice|Add-WindowsPackage|Remove-WindowsPackage|Remove-AppxPackage|Remove-AppxProvisionedPackage|Set-NetAdapterAdvancedProperty|Disable-NetAdapterBinding|Set-MpPreference|Register-ScheduledTask'

function Resolve-PsArg {
    param([string] $Value, $VarTable)
    if ($null -eq $Value) { return [pscustomobject]@{ Text = ''; Reason = '' } }
    $v = Unquote $Value
    $reason = ''
    $vm = [regex]::Match($v, '^\$([A-Za-z_][A-Za-z0-9_]*)')
    if ($vm.Success) {
        $name = $vm.Groups[1].Value
        if ($VarTable.ContainsKey($name)) { $v = $VarTable[$name] }
        else { $reason = "变量`$$name" }
    }
    if ($v -match '\.PSPath|\.PSChildName|\.PSParentPath') { $reason = '对象属性' }
    return [pscustomobject]@{ Text = $v; Reason = $reason }
}

function Get-PsRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $lines = Read-Lines -Path $Path

    $varTable = @{}
    foreach ($l in $lines) {
        $vm = [regex]::Match($l, '^\s*\$([A-Za-z_][A-Za-z0-9_]*)\s*=\s*([''"])(.*?)\2\s*$')
        if ($vm.Success) { $varTable[$vm.Groups[1].Value] = $vm.Groups[3].Value }
    }

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $rawLine = $lines[$i]
        $t = $rawLine.Trim()
        if ($t -eq '' -or $t.StartsWith('#')) { continue }

        $action = ''
        $objType = ''
        $target = ''
        $oper   = ''
        $data   = ''
        $type   = ''
        $scope  = ''
        $note   = ''
        $resolvable = '是'

        $vm2 = [regex]::Match($t, "^($script:PsVerbs)\b(.*)$")
        if ($vm2.Success) {
            $action = $vm2.Groups[1].Value
            $body   = $vm2.Groups[2].Value

            $pm  = [regex]::Match($body, '-(?:Literal)?Path\s+(''[^'']*''|"[^"]*"|\$[A-Za-z_][A-Za-z0-9_.]*)')
            $nm  = [regex]::Match($body, '-Name\s+(''[^'']*''|"[^"]*"|\$[A-Za-z_][A-Za-z0-9_.]*)')
            $vm3 = [regex]::Match($body, '-Value\s+(''[^'']*''|"[^"]*"|\$[A-Za-z_][A-Za-z0-9_.]*|[0-9]+)')
            $tm  = [regex]::Match($body, '-(Type|PropertyType)\s+(\S+)')

            $pPath = Resolve-PsArg -Value $(if ($pm.Success)  { $pm.Groups[1].Value }  else { '' }) -VarTable $varTable
            $pName = Resolve-PsArg -Value $(if ($nm.Success)  { $nm.Groups[1].Value }  else { '' }) -VarTable $varTable
            $pVal  = Resolve-PsArg -Value $(if ($vm3.Success) { $vm3.Groups[1].Value } else { '' }) -VarTable $varTable

            $pPathText = $pPath.Text
            if ($pPathText -match '^(?i)(HKLM|HKCU|HKU|HKCR)(:|\\|$)|^(?i)Registry::') {
                $pPathText = ConvertTo-RegKey $pPathText
            }
            $target = $pPathText
            $objType = '键'
            if ($pName.Text -ne '') {
                $target = "$pPathText\$($pName.Text)"
                $objType = '值'
            }

            # 没有 -Path 时（如 Remove-WindowsPackage -PackageName $p），
            # 退而取第一个带值的参数，避免产出空目标的行
            if ($target -eq '') {
                $any = [regex]::Match($body, '(?:-(\w+)\s+)?(''[^'']+''|"[^"]+"|\$[A-Za-z_][A-Za-z0-9_.]*|[^\s\-][^\s]*)')
                if ($any.Success) {
                    $cand = Resolve-PsArg -Value $any.Groups[2].Value -VarTable $varTable
                    $target = $cand.Text
                    if ($cand.Reason -ne '') {
                        $resolvable = '否'
                        $note = '未解析:' + $cand.Reason
                    }
                }
            }
            $data = $pVal.Text
            if ($tm.Success) { $type = $tm.Groups[2].Value }

            if ($action -match '^(Set|New|Remove|Rename)-ItemProperty$|^Set-AtlasRegistryValue$') {
                $scope = Get-Hive $pPathText
                if ($action -eq 'Remove-ItemProperty') { $oper = 'delete' } else { $oper = 'set' }
            }
            elseif ($action -match 'Item$') {
                $hive = Get-Hive $pPathText
                if ($hive -ne '') {
                    $scope = $hive; $objType = '键'
                    if ($action -eq 'New-Item') { $oper = 'add' } else { $oper = 'delete' }
                } else {
                    $scope = '文件系统'; $objType = '文件'; $oper = 'delete'
                }
            }
            elseif ($action -match 'Service$') {
                $scope = '服务/驱动'; $objType = '服务'; $oper = 'set'
            }
            elseif ($action -match 'PnpDevice$') {
                $scope = '设备'; $objType = '设备'; $oper = 'set'
            }
            elseif ($action -match 'WindowsPackage$') {
                $scope = '组件/AppX'; $objType = '组件'; $oper = 'set'
            }
            elseif ($action -match 'Appx') {
                $scope = 'AppX'; $objType = 'AppX'; $oper = 'set'
            }
            elseif ($action -match 'NetAdapter') {
                $scope = '网络适配器'; $objType = '网络'; $oper = 'set'
            }
            elseif ($action -match 'ScheduledTask$') {
                $scope = '计划任务'; $objType = '任务'; $oper = 'set'
            }
            elseif ($action -match 'CimInstance$|MpPreference$') {
                $scope = '其它'; $objType = '命令'; $oper = 'set'
            }
            else {
                $scope = '其它'; $objType = '命令'; $oper = 'run'
            }

            $reasons = @($pPath.Reason, $pName.Reason, $pVal.Reason) | Where-Object { $_ -ne '' }
            if ($reasons.Count -gt 0) {
                $resolvable = '否'
                $note = '未解析:' + ($reasons -join '/')
            }
        }
        else {
            $tm2 = [regex]::Match($t, '^(powercfg|bcdedit|dism|netsh|wevtutil|fsutil|schtasks|reg\s+(?:add|delete|import))\b\s*(.*)$')
            if ($tm2.Success) {
                $action = $tm2.Groups[1].Value
                $target = $tm2.Groups[2].Value
                $target = $target -replace '\s*>\s*\$null.*$', ''
                $oper   = 'run'
                $scope  = '系统工具'
                $objType = '命令'
                if ($action -match 'powercfg') { $scope = '电源';     $objType = '电源' }
                if ($action -match 'bcdedit')  { $scope = '启动配置'; $objType = '启动' }
                if ($action -match 'dism')     { $scope = '组件/特性'; $objType = '组件' }
                if ($action -match 'wevtutil') { $scope = '事件日志';  $objType = '日志' }
                if ($action -match 'schtasks') { $scope = '计划任务';  $objType = '任务' }
                if ($action -match '^reg')     { $scope = '注册表';    $objType = '值' }
                if ($target -match '\$(?!null\b|_\b|true\b|false\b|env:)[A-Za-z_]') {
                    $resolvable = '否'
                    $note = '未解析:变量'
                }
            }
        }

        if (-not $action) { continue }
        if ($target.Length -gt 200) { $target = $target.Substring(0, 200) + '...' }

        [void]$rows.Add((New-Row -File $RelFile -Line ($i + 1) -Source 'ps1' -Action $action -ObjType $objType `
            -Target $target -Oper $oper -Data $data -Type $type -Scope $scope `
            -Gate '' -Resolvable $resolvable -Class '直接修改' -Note $note -Raw $t))
    }

    return $rows
}

# ================================================================
#  Settings Domains Apply 的静态展开（AST）
#
#  只解析常量表达式与常见循环：
#    - $x = @('a','b') / @{...} / 数组嵌套
#    - foreach ($v in <常量集合>) { ... }
#    - <常量集合> | ForEach-Object { ... $_ ... }
#    - 能静态判断的 if 条件只走命中的分支
#  目标：把循环写注册表的键逐条展开进清单，不依赖运行时执行。
# ================================================================

function New-AstUnknown {
    param([string] $Text = '')
    return [pscustomobject]@{ AstUnknown = $true; Text = $Text }
}

function Test-AstUnknown {
    param($Value)
    if ($null -eq $Value) { return $false }
    if ($Value -is [System.Collections.IDictionary]) { return $false }
    if ($Value -is [array]) { return $false }
    if (-not ($Value -is [System.Management.Automation.PSCustomObject])) { return $false }
    $p = $Value.PSObject.Properties['AstUnknown']
    if ($null -eq $p) { return $false }
    return [bool] $p.Value
}

function ConvertTo-AstText {
    param($Value)
    if ($null -eq $Value) { return '' }
    if (Test-AstUnknown $Value) { return [string] $Value.Text }
    if ($Value -is [bool]) {
        if ($Value) { return '$true' }
        return '$false'
    }
    if ($Value -is [System.Collections.IDictionary]) { return '@{...}' }
    if ($Value -is [array]) {
        $parts = @()
        foreach ($x in $Value) { $parts += (ConvertTo-AstText $x) }
        return ($parts -join ';')
    }
    return [string] $Value
}

function Copy-AstEnv {
    param($Env)
    $n = @{}
    foreach ($k in $Env.Keys) { $n[$k] = $Env[$k] }
    return $n
}

function Resolve-AstExpr {
    param($Node, $Env)
    if ($null -eq $Node) { return $null }

    if ($Node -is [System.Management.Automation.Language.CommandExpressionAst]) {
        return (Resolve-AstExpr $Node.Expression $Env)
    }
    if ($Node -is [System.Management.Automation.Language.StringConstantExpressionAst]) {
        return $Node.Value
    }
    if ($Node -is [System.Management.Automation.Language.ExpandableStringExpressionAst]) {
        $raw = $Node.Value
        $sb = New-Object System.Text.StringBuilder
        $pos = 0
        $hadUnknown = $false
        foreach ($ne in $Node.NestedExpressions) {
            $tok = $ne.Extent.Text
            $idx = $raw.IndexOf($tok, $pos)
            if ($idx -lt 0) { $idx = $raw.IndexOf($tok) }
            if ($idx -lt 0) { continue }
            [void] $sb.Append($raw.Substring($pos, $idx - $pos))
            $v = Resolve-AstExpr $ne $Env
            if (Test-AstUnknown $v) {
                [void] $sb.Append($tok)
                $hadUnknown = $true
            } else {
                [void] $sb.Append((ConvertTo-AstText $v))
            }
            $pos = $idx + $tok.Length
        }
        [void] $sb.Append($raw.Substring($pos))
        $text = $sb.ToString()
        if ($hadUnknown) { return (New-AstUnknown $text) }
        return $text
    }
    if ($Node -is [System.Management.Automation.Language.ConstantExpressionAst]) {
        return $Node.Value
    }
    if ($Node -is [System.Management.Automation.Language.VariableExpressionAst]) {
        $name = $Node.VariablePath.UserPath
        if ($name -match '^(?i)true$')  { return $true }
        if ($name -match '^(?i)false$') { return $false }
        if ($name -match '^(?i)null$')  { return $null }
        if ($Env.ContainsKey($name)) {
            $v = $Env[$name]
            if ($v -is [array]) { return ,$v }
            return $v
        }
        return (New-AstUnknown $Node.Extent.Text)
    }
    if ($Node -is [System.Management.Automation.Language.MemberExpressionAst]) {
        if ($Node.Static) { return (New-AstUnknown $Node.Extent.Text) }
        $base = Resolve-AstExpr $Node.Expression $Env
        if (Test-AstUnknown $base) { return (New-AstUnknown $Node.Extent.Text) }
        $mname = ''
        if ($Node.Member -is [System.Management.Automation.Language.StringConstantExpressionAst]) {
            $mname = $Node.Member.Value
        } else {
            $mv = Resolve-AstExpr $Node.Member $Env
            if (-not (Test-AstUnknown $mv)) { $mname = [string] $mv }
        }
        if ($mname -eq '') { return (New-AstUnknown $Node.Extent.Text) }
        if ($base -is [System.Collections.IDictionary]) {
            if ($mname -ieq 'Keys')  { return ,@($base.Keys) }
            if ($mname -ieq 'Values') { return ,@($base.Values) }
            if ($mname -ieq 'Count') { return $base.Count }
            if ($base.Contains($mname)) {
                $v = $base[$mname]
                if ($v -is [array]) { return ,$v }
                return $v
            }
            return (New-AstUnknown $Node.Extent.Text)
        }
        if ($base -is [array] -or $base -is [System.Collections.IList]) {
            if ($mname -ieq 'Count')  { return $base.Count }
            if ($mname -ieq 'Length') { return $base.Length }
        }
        if ($base -is [string] -and $mname -ieq 'Length') { return $base.Length }
        $prop = $base.PSObject.Properties[$mname]
        if ($null -ne $prop) {
            $v = $prop.Value
            if ($v -is [array]) { return ,$v }
            return $v
        }
        return (New-AstUnknown $Node.Extent.Text)
    }
    if ($Node -is [System.Management.Automation.Language.IndexExpressionAst]) {
        $base = Resolve-AstExpr $Node.Target $Env
        $idx  = Resolve-AstExpr $Node.Index $Env
        if ((Test-AstUnknown $base) -or (Test-AstUnknown $idx)) { return (New-AstUnknown $Node.Extent.Text) }
        if ($base -is [System.Collections.IDictionary]) {
            if ($base.Contains($idx)) {
                $v = $base[$idx]
                if ($v -is [array]) { return ,$v }
                return $v
            }
            $ks = [string] $idx
            if ($base.Contains($ks)) {
                $v = $base[$ks]
                if ($v -is [array]) { return ,$v }
                return $v
            }
            return (New-AstUnknown $Node.Extent.Text)
        }
        if ($base -is [array] -or $base -is [System.Collections.IList]) {
            try {
                $v = $base[[int] $idx]
                if ($v -is [array]) { return ,$v }
                return $v
            } catch {
                return (New-AstUnknown $Node.Extent.Text)
            }
        }
        return (New-AstUnknown $Node.Extent.Text)
    }
    if ($Node -is [System.Management.Automation.Language.ArrayLiteralAst]) {
        $list = New-Object System.Collections.ArrayList
        foreach ($el in $Node.Elements) {
            [void] $list.Add((Resolve-AstExpr $el $Env))
        }
        return ,($list.ToArray())
    }
    if ($Node -is [System.Management.Automation.Language.ArrayExpressionAst]) {
        $v = Resolve-AstStatementValue -Statements $Node.SubExpression.Statements -Env $Env
        if ($null -eq $v) { return ,@() }
        if (Test-AstUnknown $v) { return $v }
        if ($v -is [array]) { return ,$v }
        return ,@($v)
    }
    if ($Node -is [System.Management.Automation.Language.HashtableAst]) {
        $h = [ordered]@{}
        foreach ($kv in $Node.KeyValuePairs) {
            $k = Resolve-AstExpr $kv.Item1 $Env
            $v = Resolve-AstExpr $kv.Item2 $Env
            if ($null -ne $k -and -not (Test-AstUnknown $k)) {
                $h[[string] $k] = $v
            }
        }
        return $h
    }
    if ($Node -is [System.Management.Automation.Language.ConvertExpressionAst]) {
        return (Resolve-AstExpr $Node.Child $Env)
    }
    if ($Node -is [System.Management.Automation.Language.SubExpressionAst]) {
        $v = Resolve-AstStatementValue -Statements $Node.SubExpression.Statements -Env $Env
        if ($v -is [array]) { return ,$v }
        return $v
    }
    if ($Node -is [System.Management.Automation.Language.ParenExpressionAst]) {
        return (Resolve-AstExpr $Node.Pipeline $Env)
    }
    if ($Node -is [System.Management.Automation.Language.PipelineAst]) {
        if ($Node.PipelineElements.Count -eq 1) {
            return (Resolve-AstExpr $Node.PipelineElements[0] $Env)
        }
        return (New-AstUnknown $Node.Extent.Text)
    }
    if ($Node -is [System.Management.Automation.Language.BinaryExpressionAst]) {
        $l = Resolve-AstExpr $Node.Left $Env
        $r = Resolve-AstExpr $Node.Right $Env
        if ((Test-AstUnknown $l) -or (Test-AstUnknown $r)) { return (New-AstUnknown $Node.Extent.Text) }
        $op = [string] $Node.Operator
        switch ($op) {
            'Eq'         { return ($l -eq $r) }
            'Ne'         { return ($l -ne $r) }
            'Ieq'        { return ($l -eq $r) }
            'Ine'        { return ($l -ne $r) }
            'And'        { return ($l -and $r) }
            'Or'         { return ($l -or $r) }
            'Match'      { return ($l -match $r) }
            'NotMatch'   { return ($l -notmatch $r) }
            'Contains'   { return ($l -contains $r) }
            'NotContains'{ return ($l -notcontains $r) }
            'Gt'         { return ($l -gt $r) }
            'Ge'         { return ($l -ge $r) }
            'Lt'         { return ($l -lt $r) }
            'Le'         { return ($l -le $r) }
        }
        return (New-AstUnknown $Node.Extent.Text)
    }
    if ($Node -is [System.Management.Automation.Language.UnaryExpressionAst]) {
        $v = Resolve-AstExpr $Node.Child $Env
        if (Test-AstUnknown $v) { return (New-AstUnknown $Node.Extent.Text) }
        $kind = [string] $Node.TokenKind
        if ($kind -eq 'Not')   { return (-not $v) }
        if ($kind -eq 'Minus') { return (-$v) }
        if ($kind -eq 'Plus')  { return (+$v) }
        return (New-AstUnknown $Node.Extent.Text)
    }
    if ($Node -is [System.Management.Automation.Language.IfStatementAst]) {
        foreach ($clause in $Node.Clauses) {
            $cond = Resolve-AstExpr $clause.Item1 $Env
            if (Test-AstUnknown $cond) { return (New-AstUnknown $Node.Extent.Text) }
            if ($cond) {
                $e2 = Copy-AstEnv $Env
                $v = Resolve-AstStatementValue -Statements $clause.Item2.Statements -Env $e2
                if ($v -is [array]) { return ,$v }
                return $v
            }
        }
        if ($null -ne $Node.ElseClause) {
            $e2 = Copy-AstEnv $Env
            $v = Resolve-AstStatementValue -Statements $Node.ElseClause.Statements -Env $e2
            if ($v -is [array]) { return ,$v }
            return $v
        }
        return $null
    }
    return (New-AstUnknown $Node.Extent.Text)
}

function Resolve-AstStatementValue {
    param($Statements, $Env)
    $last = $null
    foreach ($st in @($Statements)) {
        if ($st -is [System.Management.Automation.Language.AssignmentStatementAst]) {
            if ($st.Left -is [System.Management.Automation.Language.VariableExpressionAst]) {
                $name = $st.Left.VariablePath.UserPath
                $v = Resolve-AstExpr $st.Right $Env
                $Env[$name] = $v
                $last = $v
            }
        } elseif ($st -is [System.Management.Automation.Language.PipelineAst]) {
            $last = Resolve-AstExpr $st $Env
        } elseif ($st -is [System.Management.Automation.Language.CommandExpressionAst]) {
            $last = Resolve-AstExpr $st $Env
        } elseif ($st -is [System.Management.Automation.Language.StatementBlockAst]) {
            $last = Resolve-AstStatementValue -Statements $st.Statements -Env $Env
        }
    }
    if ($last -is [array]) { return ,$last }
    return $last
}

function Get-AstCommandName {
    param($CommandAst)
    if ($null -eq $CommandAst -or $null -eq $CommandAst.CommandElements) { return '' }
    if ($CommandAst.CommandElements.Count -eq 0) { return '' }
    $first = $CommandAst.CommandElements[0]
    if ($first -is [System.Management.Automation.Language.StringConstantExpressionAst]) { return $first.Value }
    if ($first -is [System.Management.Automation.Language.GenericToken]) { return $first.Text }
    return ''
}

function Get-AstCommandCall {
    param($CommandAst, $Env)
    $elements = @($CommandAst.CommandElements)
    $name = Get-AstCommandName $CommandAst
    $named = @{}
    $positional = New-Object System.Collections.ArrayList
    $switchParams = @('force','recurse','whatif','confirm','passthru','wait','verbose','debug','nonewline','silent','ignoreerrors','asjob')
    $i = 1
    while ($i -lt $elements.Count) {
        $el = $elements[$i]
        if ($el -is [System.Management.Automation.Language.CommandParameterAst]) {
            $pn = $el.ParameterName.ToLower()
            $valNode = $null
            if ($null -ne $el.Argument) {
                $valNode = $el.Argument
            } elseif (($switchParams -notcontains $pn) -and ($i + 1 -lt $elements.Count) -and
                      -not ($elements[$i + 1] -is [System.Management.Automation.Language.CommandParameterAst])) {
                $valNode = $elements[$i + 1]
                $i++
            }
            if ($null -ne $valNode) { $named[$pn] = Resolve-AstExpr $valNode $Env }
            else { $named[$pn] = $true }
        } else {
            [void] $positional.Add((Resolve-AstExpr $el $Env))
        }
        $i++
    }
    return [pscustomobject]@{ Name = $name; Named = $named; Positional = $positional }
}

function New-DomainPsRow {
    param($Call, [int] $Line, [string] $RelFile, [string] $RawText)

    $verb = $Call.Name
    if ([string]::IsNullOrWhiteSpace($verb)) { return $null }
    if ($verb -notmatch "^($script:PsVerbs)$") { return $null }

    $named = $Call.Named
    $pos = $Call.Positional
    $unresolved = New-Object System.Collections.ArrayList

    $action = $verb
    $objType = ''
    $target = ''
    $oper = ''
    $data = ''
    $type = ''
    $scope = ''
    $note = ''

    $pathVal = $null; $hasPath = $false
    if ($named.ContainsKey('path')) { $pathVal = $named['path']; $hasPath = $true }
    elseif ($named.ContainsKey('literalpath')) { $pathVal = $named['literalpath']; $hasPath = $true }

    $nameVal = $null; $hasName = $named.ContainsKey('name')
    if ($hasName) { $nameVal = $named['name'] }

    $valueVal = $null; $hasValue = $named.ContainsKey('value')
    if ($hasValue) { $valueVal = $named['value'] }

    if ($named.ContainsKey('type')) { $type = ConvertTo-AstText $named['type'] }
    elseif ($named.ContainsKey('propertytype')) { $type = ConvertTo-AstText $named['propertytype'] }

    if (@('Set-AtlasRegistryValue','Set-ItemProperty','New-ItemProperty','Remove-ItemProperty','Rename-ItemProperty') -contains $verb) {
        $pathText = ''
        if ($hasPath -and -not (Test-AstUnknown $pathVal)) {
            $pathText = ConvertTo-RegKey (ConvertTo-AstText $pathVal)
        } elseif ($hasPath) {
            $pathText = [string] $pathVal.Text
            [void] $unresolved.Add($pathText)
        } else {
            [void] $unresolved.Add('缺少Path')
        }

        $nameText = ''
        $hasNameValue = $false
        if ($hasName) {
            if (Test-AstUnknown $nameVal) {
                $nameText = [string] $nameVal.Text
                [void] $unresolved.Add($nameText)
            } else {
                $nameText = ConvertTo-AstText $nameVal
            }
            $hasNameValue = $true
        }
        if ($hasNameValue) { $target = "$pathText\$nameText" }
        else { $target = "$pathText\(默认)" }

        $objType = '值'
        $scope = Get-Hive $pathText
        if ($verb -eq 'Remove-ItemProperty') { $oper = 'delete' } else { $oper = 'set' }

        if ($hasValue) {
            if (Test-AstUnknown $valueVal) {
                $data = [string] $valueVal.Text
                [void] $unresolved.Add($data)
            } else {
                $data = ConvertTo-AstText $valueVal
            }
        }
    }
    elseif ($verb -eq 'New-Item' -or $verb -eq 'Remove-Item') {
        $pathText = ''
        if ($hasPath -and -not (Test-AstUnknown $pathVal)) {
            $rawPath = ConvertTo-AstText $pathVal
            $pathText = ConvertTo-RegKey $rawPath
        } elseif ($hasPath) {
            $pathText = [string] $pathVal.Text
            [void] $unresolved.Add($pathText)
        } else {
            [void] $unresolved.Add('缺少Path')
        }
        $target = $pathText
        $hive = Get-Hive $pathText
        if ($hive -ne '') {
            $objType = '键'
            $scope = $hive
            if ($verb -eq 'New-Item') { $oper = 'add' } else { $oper = 'delete' }
        } else {
            $objType = '文件'
            $scope = '文件系统'
            $oper = 'delete'
        }
    }
    elseif (@('Set-Service','Stop-Service','Start-Service') -contains $verb) {
        $svcVal = $null; $hasSvc = $false
        if ($named.ContainsKey('name')) { $svcVal = $named['name']; $hasSvc = $true }
        elseif ($pos.Count -gt 0) { $svcVal = $pos[0]; $hasSvc = $true }
        if ($hasSvc -and -not (Test-AstUnknown $svcVal)) {
            $target = ConvertTo-AstText $svcVal
        } elseif ($hasSvc) {
            $target = [string] $svcVal.Text
            [void] $unresolved.Add($target)
        }
        $objType = '服务'
        $scope = '服务/驱动'
        if ($verb -eq 'Set-Service') {
            $oper = 'set'
            if ($named.ContainsKey('startuptype') -and -not (Test-AstUnknown $named['startuptype'])) {
                $st = (ConvertTo-AstText $named['startuptype']).ToLowerInvariant()
                $map = @{ 'boot' = '0'; 'system' = '1'; 'automatic' = '2'; 'auto' = '2'; 'manual' = '3'; 'disabled' = '4' }
                if ($map.ContainsKey($st)) { $data = 'startup=' + $map[$st] }
            }
        } elseif ($verb -eq 'Stop-Service') {
            $oper = 'stop'
        } else {
            $oper = 'start'
        }
    }
    else {
        $targetVal = $null; $hasTarget = $false
        if ($pos.Count -gt 0) { $targetVal = $pos[0]; $hasTarget = $true }
        elseif ($named.ContainsKey('name')) { $targetVal = $named['name']; $hasTarget = $true }
        elseif ($hasPath) { $targetVal = $pathVal; $hasTarget = $true }
        if ($hasTarget -and -not (Test-AstUnknown $targetVal)) {
            $target = ConvertTo-AstText $targetVal
        } elseif ($hasTarget) {
            $target = [string] $targetVal.Text
            [void] $unresolved.Add($target)
        }
        if ($verb -match 'PnpDevice$') { $scope = '设备'; $objType = '设备'; $oper = 'set' }
        elseif ($verb -match 'WindowsPackage$') { $scope = '组件/AppX'; $objType = '组件'; $oper = 'set' }
        elseif ($verb -match 'Appx') { $scope = 'AppX'; $objType = 'AppX'; $oper = 'set' }
        elseif ($verb -match 'NetAdapter') { $scope = '网络适配器'; $objType = '网络'; $oper = 'set' }
        elseif ($verb -match 'ScheduledTask$') { $scope = '计划任务'; $objType = '任务'; $oper = 'set' }
        elseif ($verb -match 'CimInstance$|MpPreference$') { $scope = '其它'; $objType = '命令'; $oper = 'set' }
        else { $scope = '其它'; $objType = '命令'; $oper = 'run' }
    }

    $resolvable = '是'
    if ($unresolved.Count -gt 0) {
        $resolvable = '否'
        $parts = @()
        foreach ($u in $unresolved) {
            if ([string]$u -ne '') { $parts += [string]$u }
        }
        $note = '未解析:' + (($parts | Select-Object -Unique) -join '/')
    }

    if ($target.Length -gt 200) { $target = $target.Substring(0, 200) + '...' }

    return (New-Row -File $RelFile -Line $Line -Source 'ps1' -Action $action -ObjType $objType `
        -Target $target -Oper $oper -Data $data -Type $type -Scope $scope `
        -Gate '' -Resolvable $resolvable -Class '直接修改' -Note $note -Raw $RawText)
}

function Visit-DomainCommand {
    param($CommandAst, $Env, $Rows, [string] $RelFile)
    $call = Get-AstCommandCall -CommandAst $CommandAst -Env $Env
    if ([string]::IsNullOrWhiteSpace($call.Name)) { return }
    $line = $CommandAst.Extent.StartLineNumber
    $raw = ($CommandAst.Extent.Text -replace '\s+', ' ').Trim()
    $row = New-DomainPsRow -Call $call -Line $line -RelFile $RelFile -RawText $raw
    if ($null -ne $row) { [void] $Rows.Add($row) }
}

function Visit-DomainStatements {
    param($Statements, $Env, $Rows, [string] $RelFile)
    foreach ($st in @($Statements)) {
        Visit-DomainStatement -Node $st -Env $Env -Rows $Rows -RelFile $RelFile
    }
}

function Visit-DomainStatement {
    param($Node, $Env, $Rows, [string] $RelFile)
    if ($null -eq $Node) { return }

    if ($Node -is [System.Management.Automation.Language.AssignmentStatementAst]) {
        if ($Node.Left -is [System.Management.Automation.Language.VariableExpressionAst]) {
            $name = $Node.Left.VariablePath.UserPath
            $Env[$name] = Resolve-AstExpr $Node.Right $Env
        }
        return
    }

    if ($Node -is [System.Management.Automation.Language.PipelineAst]) {
        $els = @($Node.PipelineElements)
        if ($els.Count -ge 2) {
            $lastEl = $els[$els.Count - 1]
            if ($lastEl -is [System.Management.Automation.Language.CommandAst]) {
                $lname = Get-AstCommandName $lastEl
                if ($lname -match '^(?i)(ForEach-Object|%|foreach)$') {
                    $upVal = $null
                    if ($els.Count -eq 2) { $upVal = Resolve-AstExpr $els[0] $Env }
                    if ($null -ne $upVal -and -not (Test-AstUnknown $upVal)) {
                        $sbAst = $null
                        foreach ($ce in @($lastEl.CommandElements)) {
                            if ($ce -is [System.Management.Automation.Language.ScriptBlockExpressionAst]) { $sbAst = $ce; break }
                        }
                        if ($null -ne $sbAst) {
                            foreach ($item in @($upVal)) {
                                $e2 = Copy-AstEnv $Env
                                $e2['_'] = $item
                                Visit-DomainStatements -Statements $sbAst.ScriptBlock.EndBlock.Statements -Env $e2 -Rows $Rows -RelFile $RelFile
                            }
                        }
                    }
                    return
                }
            }
        }
        # 普通管道只解析首个命令，和逐行解析保持同粒度
        if ($els.Count -gt 0 -and $els[0] -is [System.Management.Automation.Language.CommandAst]) {
            Visit-DomainCommand -CommandAst $els[0] -Env $Env -Rows $Rows -RelFile $RelFile
        }
        return
    }

    if ($Node -is [System.Management.Automation.Language.CommandAst]) {
        Visit-DomainCommand -CommandAst $Node -Env $Env -Rows $Rows -RelFile $RelFile
        return
    }

    if ($Node -is [System.Management.Automation.Language.StatementBlockAst]) {
        Visit-DomainStatements -Statements $Node.Statements -Env $Env -Rows $Rows -RelFile $RelFile
        return
    }

    if ($Node -is [System.Management.Automation.Language.IfStatementAst]) {
        $anyUnknown = $false
        $chosen = $false
        foreach ($clause in $Node.Clauses) {
            $cond = Resolve-AstExpr $clause.Item1 $Env
            if (Test-AstUnknown $cond) {
                $anyUnknown = $true
                $e2 = Copy-AstEnv $Env
                Visit-DomainStatements -Statements $clause.Item2.Statements -Env $e2 -Rows $Rows -RelFile $RelFile
            } elseif ($cond) {
                $e2 = Copy-AstEnv $Env
                Visit-DomainStatements -Statements $clause.Item2.Statements -Env $e2 -Rows $Rows -RelFile $RelFile
                $chosen = $true
                break
            }
        }
        if ($null -ne $Node.ElseClause -and -not $chosen) {
            $e2 = Copy-AstEnv $Env
            Visit-DomainStatements -Statements $Node.ElseClause.Statements -Env $e2 -Rows $Rows -RelFile $RelFile
        }
        return
    }

    if ($Node -is [System.Management.Automation.Language.ForEachStatementAst]) {
        $varName = $Node.Variable.VariablePath.UserPath
        $vals = Resolve-AstExpr $Node.Condition $Env
        if (Test-AstUnknown $vals) {
            $e2 = Copy-AstEnv $Env
            $e2[$varName] = $vals
            Visit-DomainStatements -Statements $Node.Body.Statements -Env $e2 -Rows $Rows -RelFile $RelFile
            return
        }
        foreach ($item in @($vals)) {
            $e2 = Copy-AstEnv $Env
            $e2[$varName] = $item
            Visit-DomainStatements -Statements $Node.Body.Statements -Env $e2 -Rows $Rows -RelFile $RelFile
        }
        return
    }

    if ($Node -is [System.Management.Automation.Language.TryStatementAst]) {
        Visit-DomainStatements -Statements $Node.Body.Statements -Env $Env -Rows $Rows -RelFile $RelFile
        foreach ($cc in @($Node.CatchClauses)) {
            $e2 = Copy-AstEnv $Env
            Visit-DomainStatements -Statements $cc.Body.Statements -Env $e2 -Rows $Rows -RelFile $RelFile
        }
        if ($null -ne $Node.Finally) {
            Visit-DomainStatements -Statements $Node.Finally.Statements -Env $Env -Rows $Rows -RelFile $RelFile
        }
        return
    }

    if ($Node -is [System.Management.Automation.Language.SwitchStatementAst]) {
        Visit-DomainStatements -Statements $Node.Body.Statements -Env (Copy-AstEnv $Env) -Rows $Rows -RelFile $RelFile
        return
    }
}

function Get-DomainApplyRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $tokens = $null
    $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref] $tokens, [ref] $errors)
    if ($null -eq $ast) { return $rows }

    $rootHt = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.HashtableAst] }, $true)
    if ($null -eq $rootHt) { return $rows }

    foreach ($kv in $rootHt.KeyValuePairs) {
        $settingHt = $kv.Item2
        while ($null -ne $settingHt -and -not ($settingHt -is [System.Management.Automation.Language.HashtableAst])) {
            if ($settingHt -is [System.Management.Automation.Language.PipelineAst] -and $settingHt.PipelineElements.Count -eq 1) {
                $settingHt = $settingHt.PipelineElements[0]
            } elseif ($settingHt -is [System.Management.Automation.Language.CommandExpressionAst]) {
                $settingHt = $settingHt.Expression
            } else {
                break
            }
        }
        if ($null -eq $settingHt -or -not ($settingHt -is [System.Management.Automation.Language.HashtableAst])) { continue }

        foreach ($pkv in $settingHt.KeyValuePairs) {
            $pkey = ''
            if ($pkv.Item1 -is [System.Management.Automation.Language.StringConstantExpressionAst]) { $pkey = $pkv.Item1.Value }
            if ($pkey -ne 'Apply') { continue }

            $val = $pkv.Item2
            while ($null -ne $val -and -not ($val -is [System.Management.Automation.Language.ScriptBlockExpressionAst])) {
                if ($val -is [System.Management.Automation.Language.PipelineAst] -and $val.PipelineElements.Count -eq 1) {
                    $val = $val.PipelineElements[0]
                } elseif ($val -is [System.Management.Automation.Language.CommandExpressionAst]) {
                    $val = $val.Expression
                } else {
                    break
                }
            }
            if ($null -eq $val -or -not ($val -is [System.Management.Automation.Language.ScriptBlockExpressionAst])) { continue }

            $env = @{}
            Visit-DomainStatements -Statements $val.ScriptBlock.EndBlock.Statements -Env $env -Rows $rows -RelFile $RelFile
        }
    }

    return $rows
}

function Get-SettingsRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $lines = Read-Lines -Path $Path

    $settingName = ''
    $mode = ''
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $t = $lines[$i].Trim()

        $m1 = [regex]::Match($t, '^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*@\{$')
        if ($m1.Success) { $settingName = $m1.Groups[1].Value; continue }

        $m2 = [regex]::Match($t, "^'([^']+)'\s*=\s*@\($")
        if ($m2.Success) { $mode = $m2.Groups[1].Value; continue }

        if ($t.StartsWith('@{')) {
            $pm = [regex]::Match($t, "Path\s*=\s*'([^']+)'")
            if (-not $pm.Success) { continue }
            $path = ConvertTo-RegKey $pm.Groups[1].Value

            $nm = [regex]::Match($t, "Name\s*=\s*'([^']+)'")
            $name = ''
            if ($nm.Success) { $name = $nm.Groups[1].Value }

            $remove = ($t -match 'Remove\s*=\s*\$true')

            $val = ''
            $vm = [regex]::Match($t, "Value\s*=\s*('(?:[^']|'')*'|-?\d+|\$[A-Za-z_][A-Za-z0-9_]*)")
            if ($vm.Success) {
                $val = $vm.Groups[1].Value
                if ($val.Length -ge 2 -and $val.StartsWith("'") -and $val.EndsWith("'")) {
                    $val = $val.Substring(1, $val.Length - 2)
                    $val = $val.Replace("''", "'")
                }
            }

            $tm = [regex]::Match($t, "Type\s*=\s*'([^']+)'")
            $type = ''
            if ($tm.Success) {
                switch ($tm.Groups[1].Value.ToLower()) {
                    'dword'        { $type = 'REG_DWORD' }
                    'qword'        { $type = 'REG_QWORD' }
                    'string'       { $type = 'REG_SZ' }
                    'expandstring' { $type = 'REG_EXPAND_SZ' }
                    'multistring'  { $type = 'REG_MULTI_SZ' }
                    'binary'       { $type = 'REG_BINARY' }
                    default        { $type = $tm.Groups[1].Value }
                }
            }

            $target = $path
            $objType = '键'
            if ($name -ne '') { $target = "$path\$name"; $objType = '值' }
            $oper = if ($remove) { 'delete' } else { 'set' }
            $note = ''
            if ($settingName -ne '') { $note = "setting=$settingName mode=$mode" }

            [void]$rows.Add((New-Row -File $RelFile -Line ($i + 1) -Source 'settings' -Action 'settings 写值' -ObjType $objType `
                -Target $target -Oper $oper -Data $val -Type $type -Scope (Get-Hive $path) `
                -Gate '' -Resolvable '是' -Class '直接修改' -Note $note -Raw $t))
        }
    }
    return $rows
}

function Get-RegRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $encName = 'UTF-8 无BOM'
    $enc = New-Object System.Text.UTF8Encoding($false)
    if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
        $enc = [System.Text.Encoding]::Unicode
        $encName = 'UTF-16LE'
    } elseif ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
        $encName = 'UTF-8 BOM'
    }

    $lines = [System.IO.File]::ReadAllLines($Path, $enc)
    $curKey = ''

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i].Trim()
        if ($l -eq '') { continue }
        if ($l.StartsWith(';')) { continue }
        if ($l -match '^Windows Registry Editor') { continue }

        if ($l.StartsWith('[-')) {
            $key = ConvertTo-RegKey ($l.Substring(2).TrimEnd(']'))
            [void]$rows.Add((New-Row -File $RelFile -Line ($i + 1) -Source 'reg' -Action 'reg 删键' -ObjType '键' `
                -Target $key -Oper 'delete' -Data '' -Type '' -Scope (Get-Hive $key) `
                -Gate '' -Resolvable '是' -Class '直接修改' -Note "文件编码 $encName" -Raw $l))
            $curKey = ''
            continue
        }
        if ($l.StartsWith('[')) {
            $curKey = ConvertTo-RegKey ($l.Substring(1).TrimEnd(']'))
            [void]$rows.Add((New-Row -File $RelFile -Line ($i + 1) -Source 'reg' -Action 'reg 建键' -ObjType '键' `
                -Target $curKey -Oper 'add' -Data '' -Type '' -Scope (Get-Hive $curKey) `
                -Gate '' -Resolvable '是' -Class '直接修改' -Note "文件编码 $encName" -Raw $l))
            continue
        }

        $vm = [regex]::Match($l, '^("([^"]*)"|@)\s*=\s*(.*)$')
        if ($vm.Success) {
            if ($vm.Groups[1].Value -eq '@') { $name = '(默认)' } else { $name = $vm.Groups[2].Value }
            $val = $vm.Groups[3].Value

            $oper = 'add'
            $dtype = ''
            if ($val -eq '-') {
                $oper = 'delete'
            } elseif ($val -match '^dword:') {
                $dtype = 'REG_DWORD'
            } elseif ($val -match '^hex\(2\):') {
                $dtype = 'REG_EXPAND_SZ'
            } elseif ($val -match '^hex\(7\):') {
                $dtype = 'REG_MULTI_SZ'
            } elseif ($val -match '^hex\(b\):') {
                $dtype = 'REG_QWORD'
            } elseif ($val -match '^hex:') {
                $dtype = 'REG_BINARY'
            } elseif ($val -match '^"') {
                $dtype = 'REG_SZ'
            }

            [void]$rows.Add((New-Row -File $RelFile -Line ($i + 1) -Source 'reg' -Action 'reg 写值' -ObjType '值' `
                -Target "$curKey\$name" -Oper $oper -Data $val -Type $dtype -Scope (Get-Hive $curKey) `
                -Gate '' -Resolvable '是' -Class '直接修改' -Note "文件编码 $encName" -Raw $l))
        }
    }

    return $rows
}

function Get-CbsRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $lines = Read-Lines -Path $Path
    $entries = New-Object System.Collections.ArrayList

    $curKey = ''
    $curName = ''
    $curType = ''
    $curVal = ''
    $lineNo = 0
    $nameLine = 0

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        $t = $l.Trim()
        if ($t -eq '' -or $t.StartsWith('#')) { continue }

        $km = [regex]::Match($t, '^-\s*key_name:\s*(.*)$')
        if ($km.Success) {
            if ($curName -ne '' -and $curKey -ne '') {
                [void]$entries.Add([pscustomobject]@{ Key = $curKey; Name = $curName; Type = $curType; Data = $curVal; Line = $nameLine })
            }
            $curName = ''
            $curType = ''
            $curVal = ''

            $v = $km.Groups[1].Value.Trim()
            if ($v -eq '>-' -or $v -eq '>' -or $v -eq '|' -or $v -eq '') {
                $j = $i + 1
                while ($j -lt $lines.Count -and $lines[$j].Trim() -eq '') { $j++ }
                if ($j -lt $lines.Count) {
                    $curKey = $lines[$j].Trim()
                    $lineNo = $j + 1
                    $i = $j
                }
            } else {
                $curKey = Unquote $v
                $lineNo = $i + 1
            }
            continue
        }

        $vm = [regex]::Match($t, '^-\s*key:\s*(.*)$')
        if ($vm.Success) {
            if ($curName -ne '' -and $curKey -ne '') {
                [void]$entries.Add([pscustomobject]@{ Key = $curKey; Name = $curName; Type = $curType; Data = $curVal; Line = $nameLine })
            }
            $curName = Unquote $vm.Groups[1].Value.Trim()
            $curType = ''
            $curVal = ''
            $nameLine = $i + 1
            continue
        }

        if ($curName -ne '') {
            if ($t -match '^type:\s*(.*)$')  { $curType = Unquote $matches[1].Trim(); continue }
            if ($t -match '^value:\s*(.*)$') { $curVal  = Unquote $matches[1].Trim(); continue }
        }
    }

    if ($curName -ne '' -and $curKey -ne '') {
        [void]$entries.Add([pscustomobject]@{ Key = $curKey; Name = $curName; Type = $curType; Data = $curVal; Line = $nameLine })
    }

    foreach ($e in $entries) {
        $key = $e.Key
        if ($key -match '^HKEY_LOCAL_MACHINE\\(.*)$') { $key = 'HKLM\' + $matches[1] }
        elseif ($key -match '^HKEY_CURRENT_USER\\(.*)$') { $key = 'HKCU\' + $matches[1] }
        elseif ($key -match '^HKEY_CLASSES_ROOT\\(.*)$') { $key = 'HKCR\' + $matches[1] }
        elseif ($key -match '^HKEY_USERS\\(.*)$') { $key = 'HKU\' + $matches[1] }

        [void]$rows.Add((New-Row -File $RelFile -Line $e.Line -Source 'cbs' -Action 'cbs 写值' -ObjType '值' `
            -Target "$key\$($e.Name)" -Oper 'add' -Data "$($e.Data)" -Type "$($e.Type)" -Scope (Get-Hive $key) `
            -Gate '' -Resolvable '是' -Class '组件包' `
            -Note 'CBS 组件包安装时写入，晚于 playbook 在线写入' -Raw "key_name: $key / key: $($e.Name)"))
    }

    return $rows
}

function Add-OverlapInfo {
    param($Rows)

    $groups = @{}
    foreach ($r in $Rows) {
        if ($r.'对象类型' -ne '值') { continue }
        if ($r.'可解析' -eq '否') { continue }
        $sp = Split-RegTarget -Target $r.'目标'
        if ($null -eq $sp) { continue }
        $k = ConvertTo-RegKey $sp.Key
        if ($k -match '^HKCR\\(.*)$') { $k = 'HKLM\SOFTWARE\Classes\' + $matches[1] }
        $id = $k.ToLower() + '|' + $sp.Name.ToLower()
        if (-not $groups.ContainsKey($id)) { $groups[$id] = New-Object System.Collections.ArrayList }
        [void]$groups[$id].Add($r)
    }

    $overlaps = New-Object System.Collections.ArrayList
    foreach ($id in $groups.Keys) {
        $g = $groups[$id]
        if ($g.Count -lt 2) { continue }

        $srcs = @($g | ForEach-Object { $_.'来源' } | Select-Object -Unique)
        $hasCbs = $srcs -contains 'cbs'
        $vals = @($g | ForEach-Object { "$($_.'新值')".Trim().ToLower() } | Select-Object -Unique)

        $kind = ''
        $onlyState = (@($g | Where-Object { $_.'分类' -ne '状态库' }).Count -eq 0)
        if ($onlyState) {
            $kind = '状态库重复'
        } elseif ($hasCbs -and $srcs.Count -gt 1) {
            if ($vals.Count -le 1) { $kind = '与组件包同值' } else { $kind = '与组件包不同值' }
        } elseif ($vals.Count -gt 1) {
            $kind = '配方内不同值'
        } else {
            $kind = '重复声明'
        }

        foreach ($r in $g) { $r | Add-Member -NotePropertyName '重叠' -NotePropertyValue $kind -Force }
        [void]$overlaps.Add([pscustomobject]@{ Id = $id; Kind = $kind; Rows = $g })
    }

    foreach ($r in $Rows) {
        if (-not ($r.PSObject.Properties.Name -contains '重叠')) {
            $r | Add-Member -NotePropertyName '重叠' -NotePropertyValue '' -Force
        }
    }

    return $overlaps
}



function Add-Reachability {
    param($Rows, [string] $RootFull)

    # 1) 从 yml 的命令文本里收集被引用的脚本名
    $ref = @{}
    $rx = '([\w\-. ]+\.(?:cmd|ps1|psm1|reg|yml))'
    foreach ($r in $Rows) {
        if ($r.'来源' -ne 'yml') { continue }
        foreach ($m in [regex]::Matches("$($r.'目标')", $rx)) {
            $n = [System.IO.Path]::GetFileName($m.Groups[1].Value).ToLower()
            if ($n) { $ref[$n] = $true }
        }
    }

    # 2) 被引用脚本内部还会再引用（跑两轮足够覆盖两层）
    for ($pass = 0; $pass -lt 2; $pass++) {
        $files = @(Get-ChildItem -LiteralPath $RootFull -Recurse -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -in '.cmd', '.ps1', '.psm1', '.reg' })
        foreach ($f in $files) {
            # (default).cmd 由 Set_Defaults.ps1 通配执行，本身没人按名字引用，
            # 但它里面 import 的 .reg / 调用的脚本同样可达
            $isRoot = $ref.ContainsKey($f.Name.ToLower()) -or ($f.Name -match '\(default\)\.cmd$')
            if (-not $isRoot) { continue }
            try {
                $txt = (Read-Lines -Path $f.FullName) -join ' '
                foreach ($m in [regex]::Matches($txt, $rx)) {
                    $n = [System.IO.Path]::GetFileName($m.Groups[1].Value).ToLower()
                    if ($n) { $ref[$n] = $true }
                }
            } catch { }
        }
    }

    # 3) yml 任务图：从 custom.yml 出发，只认 !task 能走到的文件
    $taskMap = @{}
    foreach ($r in $Rows) {
        if ("$($r.'动作')" -ne '!task') { continue }
        $f = "$($r.'文件')".ToLower()
        if (-not $taskMap.ContainsKey($f)) { $taskMap[$f] = New-Object System.Collections.ArrayList }
        [void]$taskMap[$f].Add("$($r.'目标')")
    }
    $ymlReach = @{}
    $ymlReach['configuration\custom.yml'] = $true
    $queue = New-Object System.Collections.ArrayList
    [void]$queue.Add('configuration\custom.yml')
    while ($queue.Count -gt 0) {
        $cur = $queue[0]
        $queue.RemoveAt(0)
        if (-not $taskMap.ContainsKey($cur)) { continue }
        foreach ($tgt in $taskMap[$cur]) {
            $p2 = ('configuration\' + ($tgt -replace '/', '\')).ToLower()
            if (-not $ymlReach.ContainsKey($p2)) {
                $ymlReach[$p2] = $true
                [void]$queue.Add($p2)
            }
        }
    }

    # 4) 打标记
    foreach ($r in $Rows) {
        $src = "$($r.'来源')"
        $f = "$($r.'文件')"
        $name = [System.IO.Path]::GetFileName($f).ToLower()
        $reach = '否'
        if ($src -eq 'cbs') {
            $reach = '是'
        } elseif ($src -eq 'yml') {
            if ($ymlReach.ContainsKey($f.ToLower())) { $reach = '是' }
        } elseif ($name -match '\(default\)\.cmd$') {
            $reach = '是'   # Set_Defaults.ps1 通配执行
        } elseif ($ref.ContainsKey($name)) {
            $reach = '是'
        }
        $r | Add-Member -NotePropertyName '可达' -NotePropertyValue $reach -Force
    }
}

function Get-YamlSyntaxRows {
    param([string] $Path, [string] $RelFile)

    $rows = New-Object System.Collections.ArrayList
    $valid = @('0', 'a', 'b', 't', 'n', 'v', 'f', 'r', 'e', ' ', '"', '/', '\', 'N', '_', 'L', 'P', 'x', 'u', 'U')
    $lines = Read-Lines -Path $Path
    $blockIndent = -1

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $l = $lines[$i]
        $ind = Get-Indent -Line $l

        # 块标量内部是纯文本，不做转义解析
        if ($blockIndent -ge 0) {
            if ($l.Trim() -eq '' -or $ind -gt $blockIndent) { continue }
            $blockIndent = -1
        }
        if ($l -match '^\s*[^\s#][^:]*:\s*[|>][-+]?\s*$') { $blockIndent = $ind; continue }
        if ($l.TrimStart().StartsWith('#')) { continue }

        $inS = $false
        $inD = $false
        for ($j = 0; $j -lt $l.Length; $j++) {
            $c = $l[$j]

            if ($inS) {
                if ($c -eq "'") {
                    if ($j + 1 -lt $l.Length -and $l[$j + 1] -eq "'") { $j++ } else { $inS = $false }
                }
                continue
            }
            if ($inD) {
                if ($c -eq '\') {
                    if ($j + 1 -lt $l.Length) {
                        $n = $l[$j + 1]
                        if ($valid -notcontains ([string]$n)) {
                            [void]$rows.Add((New-Row -File $RelFile -Line ($i + 1) -Source 'yml' -Action 'YAML 语法' -ObjType '语法' `
                                -Target ('\' + $n) -Oper 'error' -Data '' -Type '' -Scope '' `
                                -Gate '' -Resolvable '是' -Class '语法错误' `
                                -Note '双引号标量里的非法转义，AME 会报 SyntaxErrorException；改用单引号' -Raw $l.Trim()))
                        }
                        $j++
                    }
                    continue
                }
                if ($c -eq '"') { $inD = $false }
                continue
            }
            if ($c -eq "'") { $inS = $true; continue }
            if ($c -eq '"') { $inD = $true; continue }
        }
    }
    return $rows
}

function Invoke-BuildList {
    if (-not (Test-Path $Root)) {
        Write-Host "[x] playbook 根目录不存在：$Root" -ForegroundColor Red
        return
    }
    $rootFull = (Resolve-Path $Root).Path

    Write-Host ''
    Write-Host '扫描 playbook: ' -NoNewline
    Write-Host $rootFull -ForegroundColor Cyan
    Write-Host ''

    $files = @(Get-ChildItem -Path $rootFull -Recurse -File | Where-Object {
        $_.Extension -in '.yml', '.cmd', '.ps1', '.psm1', '.reg'
    })

    # 组件包配置在 src/sxsc，同样会写注册表，且写入晚于 playbook 在线写入
    $sxscDir = Join-Path (Split-Path -Parent $rootFull) 'sxsc'
    if (Test-Path -LiteralPath $sxscDir) {
        $files += @(Get-ChildItem -LiteralPath $sxscDir -File -Filter '*.yaml')
        Write-Host ('附带扫描组件包: {0}' -f $sxscDir) -ForegroundColor DarkGray
    }

    $all = New-Object System.Collections.ArrayList
    $n = 0
    foreach ($f in $files) {
        if ($f.FullName.StartsWith($rootFull)) {
            $rel = $f.FullName.Substring($rootFull.Length + 1)
        } else {
            $rel = '..\sxsc\' + $f.Name
        }
        $n++
        if ($n % 100 -eq 0) { Write-Host ("  已扫描 {0}/{1} ..." -f $n, $files.Count) }

        switch ($f.Extension.ToLower()) {
            '.yml'  {
                $r = Get-YamlRows -Path $f.FullName -RelFile $rel
                foreach ($sr in (Get-YamlSyntaxRows -Path $f.FullName -RelFile $rel)) { [void]$all.Add($sr) }
            }
            '.yaml' { $r = Get-CbsRows  -Path $f.FullName -RelFile $rel }
            '.cmd'  { $r = Get-CmdRows  -Path $f.FullName -RelFile $rel }
            '.ps1'  {
                if ($rel -match 'Modules\\Settings\\Domains\\') {
                    $r = @(Get-DomainApplyRows -Path $f.FullName -RelFile $rel) + @(Get-SettingsRows -Path $f.FullName -RelFile $rel)
                } else {
                    $r = Get-PsRows -Path $f.FullName -RelFile $rel
                }
            }
            '.psm1' { $r = Get-PsRows   -Path $f.FullName -RelFile $rel }
            '.reg'  { $r = Get-RegRows  -Path $f.FullName -RelFile $rel }
            default { $r = @() }
        }
        foreach ($row in $r) { [void]$all.Add($row) }
    }

    if ($all.Count -eq 0) {
        Write-Host '[!] 没有扫到任何改动语句。' -ForegroundColor Yellow
        return
    }

    $overlaps = Add-OverlapInfo -Rows $all

    # 自校验：Domains 数据表里 Path = 出现次数必须等于解析出的 settings 行数，
    # 否则说明解析器没识别出某些写法（静默漏抓比漏改更危险）。
    $domainFiles = @(Get-ChildItem -Path $rootFull -Recurse -File -Filter '*.ps1' |
        Where-Object { $_.FullName -match 'Modules\\Settings\\Domains\\' })
    $pathCount = 0
    foreach ($df in $domainFiles) {
        $pathCount += ([regex]::Matches((Read-Lines -Path $df.FullName) -join "`n", "Path\s*=\s*'")).Count
    }
    $settingsRows = @($all | Where-Object { $_.'来源' -eq 'settings' }).Count
    if ($pathCount -ne $settingsRows) {
        Write-Warning "自校验失败：Domains 中 Path= 出现 $pathCount 次，但 settings 来源解析出 $settingsRows 行"
    } else {
        Write-Host "[√] settings 自校验通过：$settingsRows 行" -ForegroundColor Green
    }

    Add-Reachability -Rows $all -RootFull $rootFull
    [void](Get-IgnorePatterns)   # 首次运行就把忽略规则文件落盘，便于手工编辑

    ($all | Sort-Object '文件', '行号') | Export-Csv -Path $listCsv -NoTypeInformation -Encoding UTF8

    Write-Host ''
    Write-Host ('[√] 改动清单 {0} 条 → {1}' -f $all.Count, $listCsv) -ForegroundColor Green
    Write-Host ('[√] 重叠声明 {0} 处（见清单「重叠」列）' -f $overlaps.Count) -ForegroundColor Green

    $syntax = @($all | Where-Object { $_.'分类' -eq '语法错误' })
    if ($syntax.Count -gt 0) {
        Write-Host ''
        Write-Host ('[!] 发现 {0} 处 YAML 语法问题，AME 会加载失败：' -f $syntax.Count) -ForegroundColor Red
        foreach ($s in $syntax) {
            Write-Host ('    {0}:{1}  {2}' -f $s.'文件', $s.'行号', $s.'原始行') -ForegroundColor Red
        }
    }
    Write-Host ''
    Write-Host '按分类:' -ForegroundColor Cyan
    $all | Group-Object '分类' | Sort-Object Count -Descending | ForEach-Object {
        Write-Host ('  {0,-10} {1,6}' -f $_.Name, $_.Count)
    }
    Write-Host ''
    Write-Host ('可解析 {0} / 部分 {1} / 否 {2}' -f `
        ($all | Where-Object { $_.'可解析' -eq '是' }).Count, `
        ($all | Where-Object { $_.'可解析' -eq '部分' }).Count, `
        ($all | Where-Object { $_.'可解析' -eq '否' }).Count) -ForegroundColor Cyan
}

# ================================================================
#  模式二：快照
# ================================================================

function Read-RegKeyValues {
    param([string] $KeyPath)
    $out = [pscustomobject]@{ Exists = $false; Values = @{} }
    $kp = ConvertTo-RegKey $KeyPath
    $ps = "Registry::$kp"
    if (-not (Test-Path -LiteralPath $ps)) { return $out }
    $out.Exists = $true
    try {
        $item = Get-Item -LiteralPath $ps -ErrorAction Stop
        foreach ($n in $item.GetValueNames()) {
            $kind = ''
            try { $kind = $item.GetValueKind($n).ToString() } catch { }
            $raw = $null
            try { $raw = $item.GetValue($n, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) } catch { }
            if ($raw -is [byte[]]) {
                $data = ($raw | ForEach-Object { $_.ToString('x2') }) -join ''
            } elseif ($raw -is [array]) {
                $data = ($raw -join ';')
            } elseif ($null -eq $raw) {
                $data = ''
            } else {
                $data = [string]$raw
            }
            $out.Values[$n] = [pscustomobject]@{ Type = $kind; Data = $data }
        }
    } catch { }
    return $out
}

function Get-TargetRegistryRows {
    $keys = @{}

    # 1) 清单声明的目标键（不含按 SID 展开的）
    if (Test-Path -LiteralPath $listCsv) {
        foreach ($r in @(Import-Csv -Path $listCsv)) {
            if ($r.'对象类型' -ne '值' -and $r.'对象类型' -ne '键') { continue }
            if ($r.'可解析' -eq '否') { continue }
            $t = $r.'目标'
            if ($t -match '<SID>') { continue }
            $t = ConvertTo-RegKey $t
            if ($t -notmatch '^(HKLM|HKCU|HKU|HKCR)\\') { continue }
            $sp = Split-RegTarget -Target $t
            if ($null -eq $sp) { $k0 = $t } else { $k0 = $sp.Key }
            # HKCR 在快照里没有独立根，统一落到 HKLM\SOFTWARE\Classes
            if ($k0 -match '^HKCR\\(.*)$') { $k0 = 'HKLM\SOFTWARE\Classes\' + $matches[1] }
            $keys[$k0] = $true
        }
    } else {
        Write-Host ''
        Write-Host '  [!] 未找到改动清单，注册表只采集关注子树；先跑 -b 才能覆盖清单目标' -ForegroundColor Yellow
    }

    # 2) 关注子树：策略区 + Atlas 状态库（发现未声明改动的高信号区）
    foreach ($w in @('HKLM\SOFTWARE\Policies', 'HKCU\SOFTWARE\Policies', 'HKLM\SOFTWARE\AtlasOS')) {
        $ps = "Registry::$w"
        if (-not (Test-Path -LiteralPath $ps)) { continue }
        $keys[$w] = $true
        try {
            Get-ChildItem -LiteralPath $ps -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
                $keys[(ConvertTo-RegKey $_.Name)] = $true
            }
        } catch { }
    }

    # 3) 服务启动类型
    try {
        Get-ChildItem -LiteralPath 'Registry::HKLM\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue | ForEach-Object {
            $keys[(ConvertTo-RegKey $_.Name)] = $true
        }
    } catch { }

    $rows = New-Object System.Collections.ArrayList
    $n = 0
    foreach ($k in $keys.Keys) {
        $n++
        if ($n % 500 -eq 0) { Write-Host '.' -NoNewline }
        $st = Read-RegKeyValues -KeyPath $k
        if (-not $st.Exists) { continue }
        [void]$rows.Add([pscustomobject]@{ '类别' = '注册表'; '对象' = $k; '项目' = '<<KEY>>'; '值' = ''; '附加' = '' })
        foreach ($vn in $st.Values.Keys) {
            $v = $st.Values[$vn]
            [void]$rows.Add([pscustomobject]@{ '类别' = '注册表'; '对象' = $k; '项目' = $vn; '值' = $v.Data; '附加' = $v.Type })
        }
    }
    return $rows
}

function Write-Collector {
    param([string] $Name, [scriptblock] $Block, $Rows)
    try {
        & $Block
    } catch {
        [void]$Rows.Add([pscustomobject]@{
            '类别' = '采集失败'; '对象' = $Name; '项目' = ''
            '值'   = "$($_.Exception.Message)"; '附加' = ''
        })
        Write-Host ("  [!] {0} 失败" -f $Name) -ForegroundColor Yellow
    }
}

function Invoke-Snapshot {
    param([string] $SnapshotTag)

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $snapFile = Join-Path $OutDir ("快照-{0}-{1}.csv" -f $SnapshotTag, $stamp)

    $rows = New-Object System.Collections.ArrayList

    Write-Host ''
    Write-Host ("开始采集快照 [{0}] → {1}" -f $SnapshotTag, $snapFile) -ForegroundColor Cyan
    Write-Host ''

    # ---------- 注册表 ----------
    Write-Host '  注册表 ...' -NoNewline
    Write-Collector -Name '注册表' -Rows $rows -Block {
        foreach ($r in (Get-TargetRegistryRows)) { [void]$rows.Add($r) }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 服务 / 驱动 ----------
    Write-Host '  服务与驱动 ...' -NoNewline
    Write-Collector -Name '服务' -Rows $rows -Block {
        foreach ($s in (Get-CimInstance -ClassName Win32_Service -ErrorAction Stop)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '服务'; '对象' = $s.Name; '项目' = '启动类型'; '值' = "$($s.StartMode)"; '附加' = "$($s.State)" })
        }
        foreach ($s in (Get-CimInstance -ClassName Win32_SystemDriver -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '驱动'; '对象' = $s.Name; '项目' = '启动类型'; '值' = "$($s.StartMode)"; '附加' = "$($s.State)" })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 计划任务 ----------
    Write-Host '  计划任务 ...' -NoNewline
    Write-Collector -Name '计划任务' -Rows $rows -Block {
        $any = $false
        foreach ($t in (Get-ScheduledTask -ErrorAction SilentlyContinue)) {
            $any = $true
            [void]$rows.Add([pscustomobject]@{ '类别' = '任务'; '对象' = ("$($t.TaskPath)$($t.TaskName)"); '项目' = '状态'; '值' = "$($t.State)"; '附加' = '' })
        }
        if (-not $any) { throw 'Get-ScheduledTask 无返回' }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- AppX ----------
    Write-Host '  AppX ...' -NoNewline
    Write-Collector -Name 'AppX' -Rows $rows -Block {
        foreach ($p in (Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = 'appx'; '对象' = "$($p.PackageFamilyName)"; '项目' = '已安装'; '值' = "$($p.Name)"; '附加' = "$($p.Version)" })
        }
        foreach ($p in (Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = 'appx'; '对象' = "$($p.PackageName)"; '项目' = '预置'; '值' = "$($p.DisplayName)"; '附加' = '' })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 组件 / 特性 ----------
    Write-Host '  组件与特性 ...' -NoNewline
    Write-Collector -Name '组件' -Rows $rows -Block {
        foreach ($f in (Get-WindowsOptionalFeature -Online -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '组件'; '对象' = "$($f.FeatureName)"; '项目' = '特性'; '值' = "$($f.State)"; '附加' = '' })
        }
        foreach ($c in (Get-WindowsCapability -Online -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '组件'; '对象' = "$($c.Name)"; '项目' = '能力'; '值' = "$($c.State)"; '附加' = '' })
        }
        foreach ($p in (Get-WindowsPackage -Online -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '组件'; '对象' = "$($p.PackageName)"; '项目' = '包'; '值' = "$($p.PackageState)"; '附加' = '' })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 设备 ----------
    Write-Host '  设备 ...' -NoNewline
    Write-Collector -Name '设备' -Rows $rows -Block {
        foreach ($d in (Get-PnpDevice -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '设备'; '对象' = "$($d.InstanceId)"; '项目' = '状态'; '值' = "$($d.Status)"; '附加' = "$($d.FriendlyName)" })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 网络 ----------
    Write-Host '  网络 ...' -NoNewline
    Write-Collector -Name '网络' -Rows $rows -Block {
        foreach ($b in (Get-NetAdapterBinding -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '网络'; '对象' = "$($b.Name)"; '项目' = "绑定:$($b.ComponentID)"; '值' = "$($b.Enabled)"; '附加' = '' })
        }
        foreach ($p in (Get-NetAdapterAdvancedProperty -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '网络'; '对象' = "$($p.Name)"; '项目' = "属性:$($p.RegistryKeyword)"; '值' = "$($p.RegistryValue)"; '附加' = '' })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 防火墙 ----------
    Write-Host '  防火墙 ...' -NoNewline
    Write-Collector -Name '防火墙' -Rows $rows -Block {
        foreach ($r in (Get-NetFirewallRule -ErrorAction SilentlyContinue)) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '防火墙'; '对象' = "$($r.Name)"; '项目' = "$($r.Direction)/$($r.Action)"; '值' = "$($r.Enabled)"; '附加' = "$($r.DisplayName)" })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 电源 ----------
    Write-Host '  电源 ...' -NoNewline
    Write-Collector -Name '电源' -Rows $rows -Block {
        $i = 0
        foreach ($l in (& powercfg.exe /q)) {
            $i++
            [void]$rows.Add([pscustomobject]@{ '类别' = '电源'; '对象' = 'powercfg /q'; '项目' = "$i"; '值' = "$l"; '附加' = '' })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 启动配置 ----------
    Write-Host '  启动配置 ...' -NoNewline
    Write-Collector -Name '启动配置' -Rows $rows -Block {
        $i = 0
        foreach ($l in (& bcdedit.exe /enum all)) {
            $i++
            [void]$rows.Add([pscustomobject]@{ '类别' = '系统'; '对象' = 'bcdedit'; '项目' = "$i"; '值' = "$l"; '附加' = '' })
        }
        $f = ((& fsutil.exe 8dot3name query C:) -join ' ')
        [void]$rows.Add([pscustomobject]@{ '类别' = '系统'; '对象' = 'fsutil 8dot3name'; '项目' = 'C:'; '值' = $f; '附加' = '' })
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 事件日志 ----------
    Write-Host '  事件日志 ...' -NoNewline
    Write-Collector -Name '事件日志' -Rows $rows -Block {
        $any = $false
        foreach ($l in (Get-WinEvent -ListLog * -ErrorAction SilentlyContinue)) {
            $any = $true
            [void]$rows.Add([pscustomobject]@{ '类别' = '日志'; '对象' = "$($l.LogName)"; '项目' = '启用'; '值' = "$($l.IsEnabled)"; '附加' = '' })
        }
        if (-not $any) { throw 'Get-WinEvent -ListLog 无返回' }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 环境变量 ----------
    Write-Host '  环境变量 ...' -NoNewline
    Write-Collector -Name '环境变量' -Rows $rows -Block {
        foreach ($scope in @('Machine', 'User')) {
            $vars = [Environment]::GetEnvironmentVariables($scope)
            foreach ($k in $vars.Keys) {
                [void]$rows.Add([pscustomobject]@{ '类别' = '环境'; '对象' = $scope; '项目' = $k; '值' = "$($vars[$k])"; '附加' = '' })
            }
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- 关键文件 ----------
    Write-Host '  关键文件 ...' -NoNewline
    Write-Collector -Name '关键文件' -Rows $rows -Block {
        foreach ($p in @(
            'C:\Windows\AtlasDesktop',
            'C:\Windows\AtlasModules',
            'C:\Windows\AtlasModules\Packages',
            'C:\Windows\AtlasModules\Packages\WinSxS',
            'C:\Windows\System32\OneDriveSetup.exe',
            'C:\Windows\SysWOW64\OneDriveSetup.exe'
        )) {
            [void]$rows.Add([pscustomobject]@{ '类别' = '文件'; '对象' = $p; '项目' = '存在'; '值' = "$((Test-Path -LiteralPath $p))"; '附加' = '' })
        }
    }
    Write-Host ' 完成' -ForegroundColor Green

    # ---------- AME 日志（顺带复制到输出目录，供 -c 直接使用） ----------
    Write-Host '  AME 日志 ...' -NoNewline
    $logCopy = Join-Path $OutDir ("AME日志-{0}-{1}.txt" -f $SnapshotTag, $stamp)
    if ($SnapshotTag -eq 'before') {
        Write-Host ' 跳过（安装前没有本次日志）' -ForegroundColor DarkGray
    } else {
        Write-Collector -Name 'AME日志' -Rows $rows -Block {
            $src = Resolve-AmeLog -Path $Logs
            if (-not $src) { throw '未找到 C:\ProgramData\AME\Logs 下的 Output.txt' }
            Copy-Item -LiteralPath $src -Destination $logCopy -Force
            [void]$rows.Add([pscustomobject]@{
                '类别' = '日志文件'; '对象' = (Split-Path -Leaf $logCopy)
                '项目' = '来源'; '值' = $src; '附加' = "$((Get-Item -LiteralPath $src).LastWriteTime)"
            })
        }
        Write-Host ' 完成' -ForegroundColor Green
    }

    # ---------- 快照信息 ----------
    $os = Get-CimInstance -ClassName Win32_OperatingSystem
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    foreach ($pair in @(
        @('标记', $SnapshotTag),
        @('时间', (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')),
        @('系统', "$($os.Caption)"),
        @('版本', "$($os.Version) (Build $($os.BuildNumber))"),
        @('架构', "$($os.OSArchitecture)"),
        @('管理员', "$isAdmin")
    )) {
        [void]$rows.Add([pscustomobject]@{ '类别' = '信息'; '对象' = $pair[0]; '项目' = ''; '值' = "$($pair[1])"; '附加' = '' })
    }

    $rows | Export-Csv -Path $snapFile -NoTypeInformation -Encoding UTF8

    $size = 0
    if (Test-Path -LiteralPath $snapFile) { $size = (Get-Item -LiteralPath $snapFile).Length / 1MB }

    Write-Host ''
    Write-Host ('[√] 快照完成 → {0}' -f $snapFile) -ForegroundColor Green
    Write-Host ('    {0} 行，{1:N2} MB' -f $rows.Count, $size) -ForegroundColor Green
    if (-not $isAdmin) {
        Write-Host '[!] 非管理员运行，组件/防火墙/计划任务/BCD 等项可能采集不全（见「采集失败」行）' -ForegroundColor Yellow
    }
    Write-Host ''
    if ($SnapshotTag -eq 'before') {
        Write-Host '下一步：安装 playbook，然后再次运行本脚本生成 after 快照。' -ForegroundColor Cyan
    } else {
        # after 快照生成后，把本轮输出目录归档为「本轮核对-<时间>」，方便保留每一轮
        $newName = '本轮核对-' + $stamp
        try {
            Rename-Item -LiteralPath $OutDir -NewName $newName -ErrorAction Stop
            Write-Host ("[√] 本轮核对已归档 → {0}" -f (Join-Path (Split-Path $OutDir -Parent) $newName)) -ForegroundColor Green
        } catch {
            Write-Host ("[!] 归档失败：{0}（目录可能被占用）" -f $_.Exception.Message) -ForegroundColor Yellow
        }
    }
}

# ================================================================
#  模式三：比对
# ================================================================

function ConvertTo-RegKey {
    param([string] $Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    $p = $Path.Trim()
    $p = $p -replace '^(?i)Registry::', ''
    $p = $p -replace '^(?i)(HKLM|HKCU|HKU|HKCR):', '$1'
    $p = $p -replace '^(?i)HKEY_LOCAL_MACHINE', 'HKLM'
    $p = $p -replace '^(?i)HKEY_CURRENT_USER',  'HKCU'
    $p = $p -replace '^(?i)HKEY_USERS',         'HKU'
    $p = $p -replace '^(?i)HKEY_CLASSES_ROOT',  'HKCR'
    return $p
}

function ConvertTo-NormRegPath {
    # 统一短名 + 把 HKCR 落到 HKLM\SOFTWARE\Classes，小写
    param([string] $Key)
    $k = ConvertTo-RegKey $Key
    if ($k -match '^HKCR\\(.*)$') { $k = 'HKLM\SOFTWARE\Classes\' + $matches[1] }
    return $k.ToLower()
}

function ConvertTo-RegValueName {
    # 清单里 /ve 写作 (默认)，快照里默认值的值名是空字符串
    param([string] $Name)
    if ($Name -eq '(默认)') { return '' }
    return $Name
}

function ConvertTo-RegValue {
    param([string] $Value)
    if ($null -eq $Value) { return '' }
    $v = $Value.Trim()
    if ($v -match '^dword:([0-9a-fA-F]{8})$') {
        return [string]([Convert]::ToInt64($matches[1], 16))
    }
    if ($v -match '^hex\([0-9a-fA-F]+\):(.*)$') {
        return ('hex:' + ($matches[1] -replace '\s', ''))
    }
    if ($v -match '^hex:(.*)$') {
        return ('hex:' + ($matches[1] -replace '\s', ''))
    }
    if ($v -match '^"([\s\S]*)"$') { return $matches[1] }
    return $v
}

function Get-IgnorePatterns {
    $file = Join-Path $OutDir '忽略规则.txt'
    if (-not (Test-Path -LiteralPath $file)) {
        $bs = [char]92
        $head = @(
            '# 未声明改动的忽略规则：每行一个子串（或 re: 开头的正则），命中「目标」即跳过'
            '# 以 # 开头为注释。首次运行时自动生成，可自行增删。'
            '# 例：脚本里用 for 循环批量写的值，清单只能记一行命令，'
            '#     快照里却是一堆具体值，这类应忽略而不是当成"未声明"。'
            ($bs + 'SvcHostSplitDisable')
            '# 每用户服务的实例键（登录时由 Windows 创建，名字带 _xxxxx 后缀）'
            ('re:Services' + $bs + $bs + '[^' + $bs + $bs + ']+_[0-9a-f]{4,}' + $bs + $bs)
            '# CPU 缓解措施：二进制值由当前系统 MitigationAuditOptions 动态计算'
            ('re:' + $bs + $bs + '(MitigationAuditOptions|MitigationOptions)$')
        )
        [System.IO.File]::WriteAllLines($file, $head, (New-Object System.Text.UTF8Encoding($true)))
    }
    $pats = New-Object System.Collections.ArrayList
    foreach ($l in (Read-Lines -Path $file)) {
        $s = $l.Trim()
        if ($s -eq '' -or $s.StartsWith('#')) { continue }
        [void]$pats.Add($s)
    }
    return $pats
}

function Test-Ignored {
    param([string] $Text, $Patterns)
    if ($null -eq $Patterns -or $Patterns.Count -eq 0) { return $false }
    foreach ($p in $Patterns) {
        if ($p.StartsWith('re:')) {
            try {
                if ([regex]::IsMatch($Text, $p.Substring(3), [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)) { return $true }
            } catch { }
        } elseif ($Text.IndexOf($p, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            return $true
        }
    }
    return $false
    }

$script:SnapCache = @{}

function Get-SnapCat {
    param([string] $Path, [string[]] $Categories)
    $out = New-Object System.Collections.ArrayList
    if (-not $Path -or -not (Test-Path -LiteralPath $Path)) { return $out }
    if (-not $script:SnapCache.ContainsKey($Path)) {
        $script:SnapCache[$Path] = @(Import-Csv -Path $Path)
    }
    foreach ($r in $script:SnapCache[$Path]) {
        if ($Categories -contains "$($r.'类别')") { [void]$out.Add($r) }
    }
    return $out
}

function Read-RegSnapshotCsv {
    param([string] $Path, $KeepKeys, [string[]] $KeepPrefixes)

    $map = @{}
    if (-not (Test-Path -LiteralPath $Path)) { return $map }

    foreach ($r in @(Import-Csv -Path $Path)) {
        if ("$($r.'类别')" -ne '注册表') { continue }
        $k = "$($r.'对象')"
        if ($k -eq '') { continue }
        # 旧快照里 HKCR 是原样存的，这里统一归到 HKLM\SOFTWARE\Classes
        if ($k -match '^HKCR\\(.*)$') { $k = 'HKLM\SOFTWARE\Classes\' + $matches[1] }
        $low = $k.ToLower()
        $keep = $KeepKeys.ContainsKey($low)
        if (-not $keep) {
            foreach ($p in $KeepPrefixes) {
                if ($low.StartsWith($p)) { $keep = $true; break }
            }
        }
        if (-not $keep) { continue }
        $name = "$($r.'项目')"
        $map[($low + '|' + $name.ToLower())] = [pscustomobject]@{
            Key  = $k
            Name = $name
            Data = "$($r.'值')"
        }
    }
    return $map
}

function Load-RegDir {
    param([string] $Dir, [string] $Label, $KeepKeys, [string[]] $KeepPrefixes)

    $f = $Dir
    if (-not $f -or -not (Test-Path -LiteralPath $f)) {
        Write-Host ('  [!] {0} 找不到快照文件: {1}' -f $Label, $f) -ForegroundColor Yellow
        return @{}
    }
    $map = Read-RegSnapshotCsv -Path $f -KeepKeys $KeepKeys -KeepPrefixes $KeepPrefixes
    Write-Host ('  {0} 注册表: {1} 项' -f $Label, $map.Count)
    return $map
}

function Split-RegTarget {
    param([string] $Target)
    $i = $Target.LastIndexOf('\')
    if ($i -lt 0) { return $null }
    return [pscustomobject]@{
        Key  = $Target.Substring(0, $i)
        Name = $Target.Substring($i + 1)
    }
}

function Hide-UserPath {
    param([string] $Text)
    if ($null -eq $Text) { return '' }
    return [regex]::Replace($Text, '(?i)([A-Z]:\\Users\\)(?!Default\b)([^\\]+)', '$1<用户名>')
}

function Read-MixedLines {
    # AME 的 Output.txt 是混合编码：自己的 [Info]/[Process] 行是 UTF-8，
    # 子进程（netsh/dism 等）的输出按系统 ANSI 写入。逐行试解码。
    param([string] $Path)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $utf8 = New-Object System.Text.UTF8Encoding($false, $true)
    $ansi = $null
    try { $ansi = [System.Text.Encoding]::GetEncoding(936) } catch { $ansi = [System.Text.Encoding]::Default }

    $out = New-Object System.Collections.ArrayList
    $start = 0
    for ($i = 0; $i -le $bytes.Length; $i++) {
        if ($i -eq $bytes.Length -or $bytes[$i] -eq 10) {
            $len = $i - $start
            if ($len -gt 0 -and $bytes[$i - 1] -eq 13) { $len-- }
            if ($len -le 0) {
                [void]$out.Add('')
            } else {
                $seg = New-Object byte[] $len
                [Array]::Copy($bytes, $start, $seg, 0, $len)
                try {
                    [void]$out.Add($utf8.GetString($seg))
                } catch {
                    [void]$out.Add($ansi.GetString($seg))
                }
            }
            $start = $i + 1
        }
    }
    if ($out.Count -gt 0 -and $out[0].StartsWith([char]0xFEFF)) {
        $out[0] = $out[0].Substring(1)
    }
    return $out
}

function Resolve-AmeLog {
    param([string] $Path)
    if (-not $Path) { $Path = 'C:\ProgramData\AME\Logs' }
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    if (-not (Get-Item -LiteralPath $Path).PSIsContainer) { return $Path }
    $cands = @(Get-ChildItem -LiteralPath $Path -Recurse -File -Filter 'Output.txt' -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending)
    if ($cands.Count -eq 0) { return $null }
    return $cands[0].FullName
}

function ConvertTo-LogCmdKey {
    param([string] $Text)
    $t = ($Text -replace '\s+', ' ').Trim().ToLower()
    if ($t.Length -gt 60) { $t = $t.Substring(0, 60) }
    return 'cmd|' + $t
}

function Read-AmeOutput {
    param([string] $File)

    $exec = @{}
    $errByKey = @{}
    $errAll = New-Object System.Collections.ArrayList
    $stderrByKey = @{}
    $curKey = ''
    $lines = Read-MixedLines -Path $File

    foreach ($raw in $lines) {
        $t = $raw.TrimEnd()
        if ($t -eq '') { continue }

        $im = [regex]::Match($t, '^\[Info \| [0-9:\.]+\]\s*(.*)$')
        if ($im.Success) {
            $msg = $im.Groups[1].Value

            $mm = [regex]::Match($msg, "^(?:Adding|Seting) value '(.*)' in key '(.*)'")
            if ($mm.Success) {
                $curKey = 'v|' + (ConvertTo-NormRegPath $mm.Groups[2].Value) + '|' + (ConvertTo-RegValueName $mm.Groups[1].Value).ToLower()
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^Deleting value '(.*)' in key '(.*)'")
            if ($mm.Success) {
                $curKey = 'vd|' + (ConvertTo-NormRegPath $mm.Groups[2].Value) + '|' + (ConvertTo-RegValueName $mm.Groups[1].Value).ToLower()
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^Adding registry key '(.*)'")
            if ($mm.Success) {
                $curKey = 'k|' + (ConvertTo-NormRegPath $mm.Groups[1].Value)
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^Deleting registry key '(.*)'")
            if ($mm.Success) {
                $curKey = 'kd|' + (ConvertTo-NormRegPath $mm.Groups[1].Value)
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^Removing APPX family '(.*)'")
            if ($mm.Success) {
                $curKey = 'appx|' + $mm.Groups[1].Value.ToLower()
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^(?:Changing|Starting|Stopping) services matching '(.*)'")
            if ($mm.Success) {
                $curKey = 'svc|' + $mm.Groups[1].Value.ToLower()
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^(?:Disabling|Enabling) scheduled task '(.*)'")
            if ($mm.Success) {
                $curKey = 'task|' + $mm.Groups[1].Value.ToLower()
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^Killing processes matching '(.*?)'")
            if ($mm.Success) {
                $curKey = 'kill|' + $mm.Groups[1].Value.ToLower()
                $exec[$curKey] = $true
                continue
            }
            # Set-AtlasSetting 在日志里是独立行，不带 "Running ... command" 前缀
            $mm = [regex]::Match($msg, "^Set-AtlasSetting -Name (\S+) -Mode (\S+)")
            if ($mm.Success) {
                $curKey = 'atlas|' + $mm.Groups[1].Value.ToLower() + '|' + $mm.Groups[2].Value.ToLower()
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^Running (?:PowerShell|cmd) command '(.*?)'")
            if ($mm.Success) {
                $curKey = ConvertTo-LogCmdKey $mm.Groups[1].Value
                $exec[$curKey] = $true
                continue
            }
            $mm = [regex]::Match($msg, "^Running '([^']*)'(?: with arguments '(.*?)')?")
            if ($mm.Success) {
                $exe = $mm.Groups[1].Value
                $arg = $mm.Groups[2].Value
                $curKey = 'run|' + ((("$exe $arg").Trim()) -replace '\s+', ' ').ToLower()
                $exec[$curKey] = $true
                continue
            }

            $em = [regex]::Match($msg, '(?:exited with error code|non-zero exit code):\s*(-?\d+)')
            if ($em.Success) {
                # 3010 / 1641 = 成功但需要重启，不算失败
                $code = 0
                try { $code = [int]$em.Groups[1].Value } catch { }
                if ($code -ne 0 -and $code -ne 3010 -and $code -ne 1641) {
                    if (-not $errByKey.ContainsKey($curKey)) { $errByKey[$curKey] = New-Object System.Collections.ArrayList }
                    [void]$errByKey[$curKey].Add("退出码 $code")
                    [void]$errAll.Add([pscustomobject]@{ 类型 = '退出码'; 动作 = $curKey; 内容 = $msg })
                }
                continue
            }
            continue
        }

        $om = [regex]::Match($t, '^\[Process \| Out \| [0-9:\.]+\]\s*\[(ERROR|WARN)\]\s*(.*)$')
        if ($om.Success) {
            $kind = $om.Groups[1].Value
            $txt = $om.Groups[2].Value
            if (-not $errByKey.ContainsKey($curKey)) { $errByKey[$curKey] = New-Object System.Collections.ArrayList }
            [void]$errByKey[$curKey].Add("$kind $txt")
            [void]$errAll.Add([pscustomobject]@{ 类型 = $kind; 动作 = $curKey; 内容 = $txt })
            continue
        }

        $sm = [regex]::Match($t, '^\[Process \| Err \| [0-9:\.]+\]\s*(.*)$')
        if ($sm.Success) {
            $txt = $sm.Groups[1].Value
            if ($txt -notmatch '^操作成功完成' -and $txt.Trim() -ne '') {
                if (-not $stderrByKey.ContainsKey($curKey)) { $stderrByKey[$curKey] = New-Object System.Collections.ArrayList }
                [void]$stderrByKey[$curKey].Add($txt.Trim())
            }
            continue
        }

        $wm = [regex]::Match($t, '^\[Warning \|[^\]]*\]\s*(.*)$')
        if ($wm.Success) {
            [void]$errAll.Add([pscustomobject]@{ 类型 = 'Warning'; 动作 = $curKey; 内容 = $wm.Groups[1].Value })
            continue
        }
    }

    # stderr 按动作聚合成一条，避免一次编译失败刷出七八行
    foreach ($k in $stderrByKey.Keys) {
        $lst = $stderrByKey[$k]
        $head = @($lst | Where-Object { $_ -notmatch '^[+\s~^]' } | Select-Object -First 2)
        if ($head.Count -eq 0) { $head = @($lst | Select-Object -First 2) }
        [void]$errAll.Add([pscustomobject]@{
            类型 = "stderr×$($lst.Count)"
            动作 = $k
            内容 = ($head -join ' / ')
        })
    }

    return [pscustomobject]@{ Exec = $exec; ErrByKey = $errByKey; Errors = $errAll }
}

function Read-AmeLogYml {
    param([string] $File)
    $out = New-Object System.Collections.ArrayList
    if (-not (Test-Path -LiteralPath $File)) { return $out }
    $lines = Read-Lines -Path $File
    $msg = ''
    $type = ''
    foreach ($l in $lines) {
        if ($l -match '^Message:\s*(.*)$') { $msg = $matches[1]; continue }
        if ($l -match '^Type:\s*(\S+)\s*$') { $type = $matches[1]; continue }
        if ($l -match '^---\s*$') {
            if ($msg -ne '' -and ($type -eq 'Error' -or $type -eq 'Warning')) {
                $clean = $msg.Trim()
                if ($clean.StartsWith("'")) { $clean = $clean.Substring(1) }
                if ($clean.EndsWith("'")) { $clean = $clean.Substring(0, $clean.Length - 1) }
                [void]$out.Add([pscustomobject]@{ 类型 = $type; 动作 = ''; 内容 = $clean })
            }
            $msg = ''
            $type = ''
        }
    }
    return $out
}

function Get-LogKey {
    param($Row)
    $t = "$($Row.'目标')"
    $ot = "$($Row.'对象类型')"
    $op = "$($Row.'操作')"
    if ($t -eq '') { return '' }

    if ($ot -eq '值') {
        $sp = Split-RegTarget -Target $t
        if ($null -eq $sp) { return '' }
        $k = ConvertTo-NormRegPath $sp.Key
        $n = (ConvertTo-RegValueName $sp.Name).ToLower()
        if ($op -eq 'delete') { return 'vd|' + $k + '|' + $n }
        return 'v|' + $k + '|' + $n
    }
    if ($ot -eq '键') {
        $k = ConvertTo-NormRegPath $t
        if ($op -eq 'delete') { return 'kd|' + $k }
        return 'k|' + $k
    }
    if ($ot -eq 'AppX') { return 'appx|' + $t.ToLower() }
    if ($ot -eq '服务') { return 'svc|' + $t.ToLower() }
    if ($ot -eq '任务') { return 'task|' + $t.ToLower() }
    if ($ot -eq '进程') { return 'kill|' + $t.ToLower() }
    if ($ot -eq '命令') {
        # Set-AtlasSetting 在日志里是独立行 "Set-AtlasSetting -Name XXX -Mode XXX"
        $mm = [regex]::Match($t, "Set-AtlasSetting -Name (\S+) -Mode (\S+)")
        if ($mm.Success) {
            return 'atlas|' + $mm.Groups[1].Value.ToLower() + '|' + $mm.Groups[2].Value.ToLower()
        }
        # !run 在日志里是 "Running 'exe' with arguments '...'"，其余是 "Running cmd/PowerShell command '...'"
        if ("$($Row.'动作')" -eq '!run') {
            return 'run|' + ((($t -replace '\s+', ' ').Trim()).ToLower())
        }
        return (ConvertTo-LogCmdKey $t)
    }
    return ''
}

function Invoke-Compare {
    if (-not (Test-Path $listCsv)) {
        Write-Host '[x] 找不到改动清单，请先运行 -b 生成。' -ForegroundColor Red
        return
    }

    $beforeDir = $From
    $afterDir  = $To
    if (-not $beforeDir -or -not $afterDir) {
        $snaps = @(Get-ChildItem -Path $OutDir -Filter '快照-*' | ForEach-Object {
            $m = [regex]::Match($_.Name, '^快照-(?<tag>.+?)-(?<ts>\d{8}-\d{6})')
            $tg = ''
            $ts = ''
            if ($m.Success) { $tg = $m.Groups['tag'].Value; $ts = $m.Groups['ts'].Value }
            [pscustomobject]@{ Path = $_.FullName; Tag = $tg; Ts = $ts }
        })

        # 优先按 before / after 标记取各自最新的一份
        if (-not $beforeDir) {
            $c = @($snaps | Where-Object { $_.Tag -eq 'before' } | Sort-Object Ts)
            if ($c.Count -gt 0) { $beforeDir = $c[$c.Count - 1].Path }
        }
        if (-not $afterDir) {
            $c = @($snaps | Where-Object { $_.Tag -eq 'after' } | Sort-Object Ts)
            if ($c.Count -gt 0) { $afterDir = $c[$c.Count - 1].Path }
        }

        # 兜底：按名字里的时间戳取最近两份，且不能和已选中的那份重复
        if (-not $beforeDir -or -not $afterDir) {
            $sorted = @($snaps | Sort-Object Ts)
            if ($sorted.Count -lt 2) {
                Write-Host ('[x] 快照不足两次（当前 {0} 个），无法比对。' -f $sorted.Count) -ForegroundColor Red
                return
            }
            if (-not $beforeDir) { $beforeDir = $sorted[$sorted.Count - 2].Path }
            if (-not $afterDir) {
                $cand = @($sorted | Where-Object { $_.Path -ne $beforeDir })
                if ($cand.Count -eq 0) {
                    Write-Host '[x] 只有一份可用快照，请用 -f / -t 指定。' -ForegroundColor Red
                    return
                }
                $afterDir = $cand[$cand.Count - 1].Path
            }
        }
    }

    if ($beforeDir -eq $afterDir) {
        Write-Host '[x] before 和 after 指向同一份快照，请检查标记或用 -f / -t 明确指定。' -ForegroundColor Red
        return
    }

    if (-not (Test-Path -LiteralPath $beforeDir) -or -not (Test-Path -LiteralPath $afterDir)) {
        Write-Host '[x] 指定的快照路径不存在。' -ForegroundColor Red
        return
    }

    Write-Host ''
    Write-Host 'before: ' -NoNewline; Write-Host $beforeDir -ForegroundColor Cyan
    Write-Host 'after : ' -NoNewline; Write-Host $afterDir  -ForegroundColor Cyan
    Write-Host ''

    $list = @(Import-Csv -Path $listCsv)
    $ignore = Get-IgnorePatterns

    # ---------- 组装注册表关注集合 ----------
    $keepKeys = @{}
    $declaredValueIds = @{}
    $regRows = New-Object System.Collections.ArrayList
    foreach ($r in $list) {
        if ($r.'对象类型' -ne '值' -and $r.'对象类型' -ne '键') { continue }
        if ($r.'作用域' -notmatch '^(HKLM|HKCU|HKU|HKCR)') { continue }
        if ($r.'可解析' -eq '否') { continue }

        $tgt = $r.'目标'
        if ($tgt -match '<SID>') { continue }

        if ($r.'对象类型' -eq '键') {
            $key = $tgt
            $vname = ''
        } else {
            $sp = Split-RegTarget -Target $tgt
            if ($null -eq $sp) { continue }
            $key = $sp.Key
            $vname = $sp.Name
        }
        $key = ConvertTo-RegKey $key

        # HKCR 是 HKLM\SOFTWARE\Classes 与 HKCU\SOFTWARE\Classes 的合并视图，
        # 快照里不存在独立的 HKCR，统一映射到 HKLM 侧比对
        if ($key -match '^HKCR\\(.*)$') { $key = 'HKLM\SOFTWARE\Classes\' + $matches[1] }

        $keepKeys[$key.ToLower()] = $true
        if ($vname -ne '') {
            $declaredValueIds[($key.ToLower() + '|' + (ConvertTo-RegValueName $vname).ToLower())] = $true
        }
        [void]$regRows.Add([pscustomobject]@{ Row = $r; Key = $key; Name = $vname })
    }

    # !service / Set_Svc 的改动落在 Services\<name>\Start，
    # 快照里会以注册表值的形式出现，要算作已声明，否则会被重复报成「未声明」
    foreach ($r in $list) {
        if ($r.'对象类型' -ne '服务') { continue }
        if ($r.'可解析' -eq '否') { continue }
        $sn = "$($r.'目标')"
        if ($sn -eq '') { continue }
        $declaredValueIds[('hklm\system\currentcontrolset\services\' + $sn.ToLower() + '|start')] = $true
    }

    $keepPrefixes = @(
        'hklm\software\policies',
        'hklm\software\atlasos',
        'hklm\system\currentcontrolset\services',
        'hklm\software\microsoft\windows\currentversion\explorer',
        'hkcu\software\policies',
        'hkcu\software\microsoft\windows\currentversion\explorer'
    )

    Write-Host '读取注册表快照 ...' -ForegroundColor Cyan
    $beforeMap = Load-RegDir -Dir $beforeDir -Label 'before' -KeepKeys $keepKeys -KeepPrefixes $keepPrefixes
    $afterMap  = Load-RegDir -Dir $afterDir  -Label 'after ' -KeepKeys $keepKeys -KeepPrefixes $keepPrefixes

    # ---------- 注册表比对 ----------
    $result = New-Object System.Collections.ArrayList
    foreach ($item in $regRows) {
        $r = $item.Row
        $declDisp = $r.'新值'
        if ($item.Name -eq '') {
            $b = $beforeMap.ContainsKey($item.Key.ToLower() + '|<<key>>')
            $a = $afterMap.ContainsKey($item.Key.ToLower() + '|<<key>>')
            $bv = ''
            $av = ''
            if ($b -and -not $a) { $status = '已删键' }
            elseif (-not $b -and $a) { $status = '已建键' }
            elseif ($b -and $a) { $status = '未变化' }
            elseif ($item.Row.'操作' -eq 'delete') { $status = '无需改动' }
            else { $status = '未生效' }
        } else {
            $id = $item.Key.ToLower() + '|' + (ConvertTo-RegValueName $item.Name).ToLower()
            $hasB = $beforeMap.ContainsKey($id)
            $hasA = $afterMap.ContainsKey($id)
            $bv = ''
            $av = ''
            if ($hasB) { $bv = $beforeMap[$id].Data }
            if ($hasA) { $av = $afterMap[$id].Data }

            $nb = ConvertTo-RegValue $bv
            $na = ConvertTo-RegValue $av
            $nd = ConvertTo-RegValue $r.'新值'
            # 输出用归一化后的值，否则 .reg 里的 "" / - 会显得和实际不符
            if ($r.'操作' -eq 'delete') { $declDisp = '(删除)' } else { $declDisp = $nd }

            if ($r.'操作' -eq 'delete') {
                if ($hasB -and -not $hasA) { $status = '已生效' }
                elseif ($hasA) { $status = '未生效' }
                else { $status = '无需改动' }
            } else {
                if (-not $hasA) {
                    if ($hasB) { $status = '未生效-值消失' }
                    else { $status = '未生效' }
                } elseif ($hasB -and ($nb -eq $na)) {
                    if ($na -eq $nd) { $status = '无需改动' }
                    else { $status = '未生效' }
                } elseif ($na -eq $nd) {
                    $status = '已生效'
                } else {
                    $status = '已生效-值不同'
                }
            }
        }

        [void]$result.Add([pscustomobject]@{
            '状态'   = $status
            '文件'   = $r.'文件'
            '行号'   = $r.'行号'
            '动作'   = $r.'动作'
            '对象类型' = $r.'对象类型'
            '目标'   = $r.'目标'
            '操作'   = $r.'操作'
            '声明值' = $declDisp
            '前值'   = $bv
            '后值'   = $av
            '分类'   = $r.'分类'
            '备注'   = $r.'备注'
        })
    }

    # ---------- 未声明但已变化 ----------
    $ignored = 0
    foreach ($k in $afterMap.Keys) {
        if ($k.EndsWith('|<<key>>')) { continue }
        if ($declaredValueIds.ContainsKey($k)) { continue }
        # AME 写 HKLM\SOFTWARE\Policies 时会同时镜像到 Wow6432Node，
        # 只要非 WOW 路径已声明，就认为这条也是声明的一部分
        if ($k.StartsWith('hklm\software\wow6432node\')) {
            $alt = $k.Replace('hklm\software\wow6432node\', 'hklm\software\')
            if ($declaredValueIds.ContainsKey($alt)) { continue }
        }
        if (-not $beforeMap.ContainsKey($k)) {
            $e = $afterMap[$k]
            if (Test-Ignored -Text ("$($e.Key)\$($e.Name)") -Patterns $ignore) { $ignored++; continue }
            [void]$result.Add([pscustomobject]@{
                '状态'   = '未声明-新增'
                '文件'   = '(未声明)'
                '行号'   = ''
                '动作'   = '(快照差异)'
                '对象类型' = '值'
                '目标'   = "$($e.Key)\$($e.Name)"
                '操作'   = 'add'
                '声明值' = ''
                '前值'   = ''
                '后值'   = $e.Data
                '分类'   = ''
                '备注'   = '快照里新出现，清单未声明'
            })
            continue
        }
        if ($beforeMap[$k].Data -ne $afterMap[$k].Data) {
            $e = $afterMap[$k]
            if (Test-Ignored -Text ("$($e.Key)\$($e.Name)") -Patterns $ignore) { $ignored++; continue }
            [void]$result.Add([pscustomobject]@{
                '状态'   = '未声明-已变化'
                '文件'   = '(未声明)'
                '行号'   = ''
                '动作'   = '(快照差异)'
                '对象类型' = '值'
                '目标'   = "$($e.Key)\$($e.Name)"
                '操作'   = 'set'
                '声明值' = ''
                '前值'   = $beforeMap[$k].Data
                '后值'   = $e.Data
                '分类'   = ''
                '备注'   = '快照里被改动，清单未声明'
            })
        }
    }

    # ---------- 服务 / 驱动 ----------
    Write-Host '比对服务 ...' -ForegroundColor Cyan
    $bSvc = Get-SnapCat -Path $beforeDir -Categories @('服务', '驱动')
    $aSvc = Get-SnapCat -Path $afterDir  -Categories @('服务', '驱动')
    if ($bSvc.Count -gt 0 -and $aSvc.Count -gt 0) {
        $bs = @{}
        $as = @{}
        foreach ($s in $bSvc) { $bs["$($s.'对象')"] = $s }
        foreach ($s in $aSvc) { $as["$($s.'对象')"] = $s }

        $declaredSvc = @{}
        $startMap = @{ '0' = 'Boot'; '1' = 'System'; '2' = 'Auto'; '3' = 'Manual'; '4' = 'Disabled' }
        foreach ($r in $list) {
            if ($r.'对象类型' -ne '服务') { continue }
            if ($r.'可解析' -eq '否') { continue }
            $name = $r.'目标'
            $declaredSvc[$name.ToLower()] = $true
            if (-not $bs.ContainsKey($name) -and -not $as.ContainsKey($name)) { continue }

            $bv = ''
            $av = ''
            if ($bs.ContainsKey($name)) { $bv = "$($bs[$name].'值')/$($bs[$name].'附加')" }
            if ($as.ContainsKey($name)) { $av = "$($as[$name].'值')/$($as[$name].'附加')" }

            $expect = ''
            if ($r.'新值' -match 'startup=([0-4])') {
                if ($startMap.ContainsKey($matches[1])) { $expect = $startMap[$matches[1]] }
            }
            elseif ($r.'操作' -eq 'stop')  { $expect = 'Stopped' }
            elseif ($r.'操作' -eq 'start') { $expect = 'Running' }

            $status = '未生效'
            if ($bv -eq '' -and $av -eq '') {
                $status = '无法判定'
            } elseif ($av -eq '') {
                # 装后服务不存在（被组件包移除或整键删除）
                $status = '已生效-服务消失'
            } elseif ($bv -ne $av) {
                if ($expect -ne '' -and $av -notlike "*$expect*") { $status = '已生效-值不同' }
                else { $status = '已生效' }
            } elseif ($expect -ne '' -and $av -like "*$expect*") {
                $status = '无需改动'
            }

            [void]$result.Add([pscustomobject]@{
                '状态' = $status; '文件' = $r.'文件'; '行号' = $r.'行号'; '动作' = $r.'动作'
                '对象类型' = '服务'; '目标' = $name; '操作' = $r.'操作'; '声明值' = $r.'新值'
                '前值' = $bv; '后值' = $av; '分类' = $r.'分类'; '备注' = $r.'备注'
            })
        }
        foreach ($k in $as.Keys) {
            if (-not $bs.ContainsKey($k)) { continue }
            if ($declaredSvc.ContainsKey($k.ToLower())) { continue }
            if ($bs[$k].'值' -ne $as[$k].'值') {
                [void]$result.Add([pscustomobject]@{
                    '状态' = '未声明-已变化'; '文件' = '(未声明)'; '行号' = ''; '动作' = '(快照差异)'
                    '对象类型' = '服务'; '目标' = $k; '操作' = 'set'; '声明值' = ''
                    '前值' = "$($bs[$k].'值')"; '后值' = "$($as[$k].'值')"; '分类' = ''
                    '备注' = '服务启动类型被改动，清单未声明'
                })
            }
        }
    }

    # ---------- 计划任务 ----------
    Write-Host '比对计划任务 ...' -ForegroundColor Cyan
    $bTask = Get-SnapCat -Path $beforeDir -Categories @('任务')
    $aTask = Get-SnapCat -Path $afterDir  -Categories @('任务')
    if ($bTask.Count -gt 0 -and $aTask.Count -gt 0) {
        $bt = @{}
        $at = @{}
        foreach ($t in $bTask) { $bt["$($t.'对象')"] = "$($t.'值')" }
        foreach ($t in $aTask) { $at["$($t.'对象')"] = "$($t.'值')" }

        foreach ($r in $list) {
            if ($r.'对象类型' -ne '任务') { continue }
            if ($r.'可解析' -eq '否') { continue }
            $name = $r.'目标'
            if ($name -notmatch '^\\') { continue }
            $bv = ''
            $av = ''
            if ($bt.ContainsKey($name)) { $bv = $bt[$name] }
            if ($at.ContainsKey($name)) { $av = $at[$name] }
            if ($bv -eq '' -and $av -eq '') { continue }

            $expect = ''
            if ($r.'操作' -eq 'disable' -or $r.'新值' -eq 'disable') { $expect = 'Disabled' }
            elseif ($r.'操作' -eq 'enable' -or $r.'新值' -eq 'enable') { $expect = 'Ready' }

            $status = '未生效'
            if ($r.'操作' -eq 'delete') {
                if ($av -eq '') { $status = '已生效' }
            } elseif ($bv -ne $av) {
                if ($expect -ne '' -and $av -ne $expect) { $status = '已生效-值不同' }
                else { $status = '已生效' }
            } elseif ($expect -ne '' -and $av -eq $expect) {
                $status = '无需改动'
            }

            [void]$result.Add([pscustomobject]@{
                '状态' = $status; '文件' = $r.'文件'; '行号' = $r.'行号'; '动作' = $r.'动作'
                '对象类型' = '任务'; '目标' = $name; '操作' = $r.'操作'; '声明值' = $r.'新值'
                '前值' = $bv; '后值' = $av; '分类' = $r.'分类'; '备注' = $r.'备注'
            })
        }
    }

    # ---------- AppX ----------
    Write-Host '比对 AppX ...' -ForegroundColor Cyan
    $bAx = @(Get-SnapCat -Path $beforeDir -Categories @('appx') | Where-Object { $_.'项目' -eq '已安装' })
    $aAx = @(Get-SnapCat -Path $afterDir  -Categories @('appx') | Where-Object { $_.'项目' -eq '已安装' })
    if ($bAx.Count -gt 0 -and $aAx.Count -gt 0) {
        $ba = @{}
        $aa = @{}
        foreach ($p in $bAx) { $ba["$($p.'对象')"] = $true }
        foreach ($p in $aAx) { $aa["$($p.'对象')"] = $true }
        foreach ($r in $list) {
            if ($r.'对象类型' -ne 'AppX') { continue }
            if ($r.'操作' -eq 'clearCache') { continue }
            $pat = $r.'目标' -replace '\*', ''
            $bHit = @($ba.Keys | Where-Object { $_ -like "*$pat*" }).Count
            $aHit = @($aa.Keys | Where-Object { $_ -like "*$pat*" }).Count
            if ($bHit -eq 0 -and $aHit -eq 0) { continue }
            $status = '未生效'
            if ($aHit -lt $bHit) { $status = '已生效' }
            [void]$result.Add([pscustomobject]@{
                '状态' = $status; '文件' = $r.'文件'; '行号' = $r.'行号'; '动作' = $r.'动作'
                '对象类型' = 'AppX'; '目标' = $r.'目标'; '操作' = $r.'操作'; '声明值' = ''
                '前值' = "命中 $bHit"; '后值' = "命中 $aHit"; '分类' = $r.'分类'; '备注' = $r.'备注'
            })
        }
    }

    # ---------- 组件特性 ----------
    Write-Host '比对组件特性 ...' -ForegroundColor Cyan
    $bF = @(Get-SnapCat -Path $beforeDir -Categories @('组件') | Where-Object { $_.'项目' -eq '特性' })
    $aF = @(Get-SnapCat -Path $afterDir  -Categories @('组件') | Where-Object { $_.'项目' -eq '特性' })
    if ($bF.Count -gt 0 -and $aF.Count -gt 0) {
        $bf = @{}
        $af = @{}
        foreach ($p in $bF) { $bf["$($p.'对象')"] = "$($p.'值')" }
        foreach ($p in $aF) { $af["$($p.'对象')"] = "$($p.'值')" }
        foreach ($k in $af.Keys) {
            if (-not $bf.ContainsKey($k)) { continue }
            if ($bf[$k] -ne $af[$k]) {
                [void]$result.Add([pscustomobject]@{
                    '状态' = '未声明-已变化'; '文件' = '(未声明)'; '行号' = ''; '动作' = '(快照差异)'
                    '对象类型' = '组件'; '目标' = $k; '操作' = 'set'; '声明值' = ''
                    '前值' = $bf[$k]; '后值' = $af[$k]; '分类' = ''; '备注' = '组件特性状态变化'
                })
            }
        }
    }

    # ---------- 设备 ----------
    Write-Host '比对设备 ...' -ForegroundColor Cyan
    $bDev = Get-SnapCat -Path $beforeDir -Categories @('设备')
    $aDev = Get-SnapCat -Path $afterDir  -Categories @('设备')
    if ($bDev.Count -gt 0 -and $aDev.Count -gt 0) {
        $bd = @{}
        $ad = @{}
        foreach ($p in $bDev) { $bd["$($p.'对象')"] = "$($p.'值')" }
        foreach ($p in $aDev) { $ad["$($p.'对象')"] = "$($p.'值')" }
        foreach ($k in $ad.Keys) {
            if (-not $bd.ContainsKey($k)) { continue }
            if ($bd[$k] -ne $ad[$k]) {
                [void]$result.Add([pscustomobject]@{
                    '状态' = '未声明-已变化'; '文件' = '(未声明)'; '行号' = ''; '动作' = '(快照差异)'
                    '对象类型' = '设备'; '目标' = $k; '操作' = 'set'; '声明值' = ''
                    '前值' = $bd[$k]; '后值' = $ad[$k]; '分类' = ''; '备注' = '设备状态变化'
                })
            }
        }
    }

    # ---------- 结合 AME 日志 ----------
    # 优先用快照时顺带复制过来的同名日志；没有才回退到 AME 日志目录
    $logFile = $null
    $logFromLocal = $false
    if (-not $Logs) {
        $suffix = ([System.IO.Path]::GetFileNameWithoutExtension($afterDir)) -replace '^快照-', ''
        $cand = Join-Path $OutDir ("AME日志-{0}.txt" -f $suffix)
        if (Test-Path -LiteralPath $cand) {
            $logFile = $cand
            $logFromLocal = $true
        }
    }
    if (-not $logFile) { $logFile = Resolve-AmeLog -Path $Logs }

    if ($logFile) {
        # 日志必须属于这次安装：时间对不上就说明不是同一轮
        $logTime = (Get-Item -LiteralPath $logFile).LastWriteTime
        if ($logFromLocal) {
            # 复制过来的日志要用快照里记的「源日志时间」，不能用复制时间
            foreach ($x in (Get-SnapCat -Path $afterDir -Categories @('日志文件'))) {
                $parsed = [datetime]::MinValue
                if ([datetime]::TryParse("$($x.'附加')", [ref]$parsed)) { $logTime = $parsed }
            }
        }
        $snapTime = $null
        foreach ($x in (Get-SnapCat -Path $afterDir -Categories @('信息'))) {
            if ("$($x.'对象')" -eq '时间') {
                try { $snapTime = [datetime]::Parse("$($x.'值')") } catch { }
            }
        }
        if ($null -ne $snapTime) {
            if ($logTime -gt $snapTime.AddHours(1) -or $logTime -lt $snapTime.AddDays(-2)) {
                Write-Host ('[!] 日志时间 {0:yyyy-MM-dd HH:mm} 与 after 快照 {1:yyyy-MM-dd HH:mm} 不是同一轮，已跳过日志判定' -f $logTime, $snapTime) -ForegroundColor Yellow
                Write-Host '    用 -l 指定本次安装的日志，或让快照时自动复制（需要管理员）' -ForegroundColor Yellow
                $logFile = $null
            }
        }
    }
    # 未被 playbook 引用的脚本（手动工具），其改动一律不算"没生效"
    $unreach = @{}
    foreach ($r in $list) {
        if ("$($r.'可达')" -eq '否') { $unreach["$($r.'文件')|$($r.'行号')"] = $true }
    }
    if ($unreach.Count -gt 0) {
        Write-Host ('  未挂载脚本条目 {0} 条，将标为「未生效-未挂载」' -f $unreach.Count) -ForegroundColor DarkGray
    }
    foreach ($res in $result) {
        if ($res.'状态' -eq '未生效' -and $unreach.ContainsKey("$($res.'文件')|$($res.'行号')")) {
            $res.'状态' = '未生效-未挂载'
        }
    }

    $logData = $null
    if ($logFile) {
        Write-Host ('读取 AME 日志: {0}' -f $logFile) -ForegroundColor Cyan
        $logData = Read-AmeOutput -File $logFile
        $ymlFile = Join-Path (Split-Path -Parent $logFile) 'Log.yml'
        foreach ($e in (Read-AmeLogYml -File $ymlFile)) { [void]$logData.Errors.Add($e) }
        Write-Host ('  执行记录 {0} 条，异常 {1} 条' -f $logData.Exec.Count, $logData.Errors.Count)
    } else {
        Write-Host '[!] 未找到 AME 日志，日志列统一标记为「无日志」' -ForegroundColor Yellow
    }

    foreach ($r in $result) {
        $r | Add-Member -NotePropertyName '日志' -NotePropertyValue '' -Force
    }

    # 组件包写入集合：用于识别「配方写了但被组件包覆盖」
    $cbsIds = @{}
    foreach ($cr in $list) {
        if ($cr.'来源' -ne 'cbs') { continue }
        $sp2 = Split-RegTarget -Target $cr.'目标'
        if ($null -eq $sp2) { continue }
        $cbsIds[($sp2.Key.ToLower() + '|' + $sp2.Name.ToLower())] = $true
    }

    # 把清单的「来源」带到结果里，用于判断日志能不能判定这一条
    $srcMap = @{}
    foreach ($lr in $list) { $srcMap["$($lr.'文件')|$($lr.'行号')"] = "$($lr.'来源')" }
    foreach ($res in $result) {
        $sv = ''
        $mk = "$($res.'文件')|$($res.'行号')"
        if ($srcMap.ContainsKey($mk)) { $sv = $srcMap[$mk] }
        $res | Add-Member -NotePropertyName '来源' -NotePropertyValue $sv -Force
    }

    if ($logData) {
        foreach ($r in $result) {
            if ($r.'文件' -eq '(未声明)') { $r.'日志' = '—'; continue }

            # AME 日志只记 !registryValue / !service 这类动作，
            # 脚本内部（.cmd/.ps1/.reg）和组件包里的逐条写入不产生日志行，
            # 这类一律标「间接写入」，不能据此判断"没执行"
            $src = "$($r.'来源')"
            if ($src -eq 'cbs') { $r.'日志' = '组件包内'; continue }
            if ($src -ne 'yml') { $r.'日志' = '间接写入'; continue }

            $key = Get-LogKey -Row $r
            if ($key -eq '') { $r.'日志' = '无法匹配'; continue }

            $done = $logData.Exec.ContainsKey($key)
            $hasErr = $logData.ErrByKey.ContainsKey($key)

            if ($done -and $hasErr) { $r.'日志' = '已执行-报错' }
            elseif ($done) { $r.'日志' = '已执行' }
            elseif ($hasErr) { $r.'日志' = '报错' }
            else { $r.'日志' = '未执行' }

            if ($r.'状态' -eq '未生效') {
                $plainKey = $key -replace '^vd?\|', ''
                if ($hasErr) { $r.'状态' = '未生效-执行失败' }
                elseif (-not $done) { $r.'状态' = '未生效-未执行' }
                elseif ($cbsIds.ContainsKey($plainKey)) { $r.'状态' = '未生效-疑被组件包覆盖' }
            }
        }
    } else {
        foreach ($r in $result) { $r.'日志' = '无日志' }
    }

    # 快照判定不了的动作类型（命令/文件/进程/电源/启动/组件…）改用日志判定
    $snapshotTypes = @('值', '键', '服务', '任务', 'AppX')
    foreach ($r in $list) {
        if ($snapshotTypes -contains $r.'对象类型') { continue }
        if ($r.'分类' -eq '编排' -or $r.'分类' -eq 'UI') { continue }
        if ($r.'可解析' -eq '否') { continue }

        $key = Get-LogKey -Row $r
        $lg = ''
        $st = ''

        if (-not $logData) {
            $lg = '无日志'
            $st = '无日志'
        } elseif ("$($r.'来源')" -eq 'cbs') {
            $lg = '组件包内'
            $st = '无法判定'
        } elseif ("$($r.'来源')" -ne 'yml') {
            $lg = '间接写入'
            $st = '无法判定'
        } elseif ($key -eq '') {
            $lg = '无法匹配'
            $st = '无法匹配'
        } else {
            $done = $logData.Exec.ContainsKey($key)
            $hasErr = $logData.ErrByKey.ContainsKey($key)
            if ($done -and $hasErr) { $lg = '已执行-报错'; $st = '执行失败' }
            elseif ($done) { $lg = '已执行'; $st = '已执行' }
            elseif ($hasErr) { $lg = '报错'; $st = '执行失败' }
            else { $lg = '未执行'; $st = '未执行' }
        }

        [void]$result.Add([pscustomobject]@{
            '状态'     = $st
            '文件'     = $r.'文件'
            '行号'     = $r.'行号'
            '动作'     = $r.'动作'
            '对象类型' = $r.'对象类型'
            '目标'     = $r.'目标'
            '操作'     = $r.'操作'
            '声明值'   = $r.'新值'
            '前值'     = ''
            '后值'     = ''
            '分类'     = $r.'分类'
            '备注'     = $r.'备注'
            '日志'     = $lg
            '来源'     = $r.'来源'
        })
    }

    # 日志异常也作为行并入结果，不单独出文件
    if ($logData -and $logData.Errors.Count -gt 0) {
        foreach ($e in $logData.Errors) {
            $c = Hide-UserPath "$($e.内容)"
            if ($c.Length -gt 300) { $c = $c.Substring(0, 300) + '...' }
            [void]$result.Add([pscustomobject]@{
                '状态'     = '日志异常'
                '文件'     = '(日志)'
                '行号'     = ''
                '动作'     = '(AME 日志)'
                '对象类型' = '日志'
                '目标'     = "$($e.动作)"
                '操作'     = ''
                '声明值'   = ''
                '前值'     = ''
                '后值'     = $c
                '分类'     = ''
                '备注'     = "$($e.类型)（stderr/Warning 未必是真失败）"
                '日志'     = ''
            })
        }
        Write-Host ('  日志异常 {0} 条已并入比对结果' -f $logData.Errors.Count) -ForegroundColor DarkGray
    }

    # ---------- 输出 ----------
    if ($result.Count -eq 0) {
        Write-Host ''
        Write-Host '[!] 没有任何可比对项。' -ForegroundColor Yellow
        return
    }

    # Export-Csv 按第一个对象的属性定表头，补齐所有行缺的列
    foreach ($res in $result) {
        foreach ($col in @('来源', '日志')) {
            if (-not ($res.PSObject.Properties.Name -contains $col)) {
                $res | Add-Member -NotePropertyName $col -NotePropertyValue '' -Force
            }
        }
    }

    ($result | Sort-Object '状态', '文件', '行号') |
        Export-Csv -Path $cmpCsv -NoTypeInformation -Encoding UTF8

    Write-Host ''
    Write-Host ('[√] 比对结果 → {0}' -f $cmpCsv) -ForegroundColor Green
    if ($ignored -gt 0) {
        Write-Host ('    另有 {0} 条按「忽略规则.txt」跳过（批量写入 / 每用户服务实例等）' -f $ignored) -ForegroundColor DarkGray
    }
    Write-Host ''
    Write-Host '状态统计:' -ForegroundColor Cyan
    $result | Group-Object '状态' | Sort-Object Count -Descending | ForEach-Object {
        Write-Host ('  {0,-22} {1,6}' -f $_.Name, $_.Count)
    }
}

# ================================================================
#  主流程
# ================================================================

if ($BuildList) {
    Invoke-BuildList
}
elseif ($Compare) {
    Invoke-Compare
}
else {
    # ---------- 快照模式（需要管理员） ----------
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) {
        Write-Host ''
        Write-Host '[!] 快照模式需要管理员权限，正在请求提权 ...' -ForegroundColor Yellow
        $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"'))
        if ($Tag)   { $argList += @('-g', $Tag) }
        if ($OutDir) { $argList += @('-o', ('"' + $OutDir + '"')) }
        $argList += '-n'
        try {
            Start-Process -FilePath (Get-Process -Id $PID).Path -Verb RunAs -ArgumentList $argList
        } catch {
            Write-Host '[x] 提权被取消。' -ForegroundColor Red
        }
        return
    }

    $snapshotTag = $Tag
    if (-not $snapshotTag) {
        $existing = @(Get-ChildItem -Path $OutDir -File -Filter '快照-*.csv' | Sort-Object Name)
        $hasBefore = @($existing | Where-Object { $_.Name -like '快照-before-*' }).Count -gt 0
        $hasAfter  = @($existing | Where-Object { $_.Name -like '快照-after-*'  }).Count -gt 0
        if (-not $hasBefore) { $snapshotTag = 'before' }
        elseif (-not $hasAfter) { $snapshotTag = 'after' }
        else {
            Write-Host ''
            Write-Host '已有 before 和 after 快照，本次标记为：' -ForegroundColor Yellow
            Write-Host '  [b] before（开始新一轮）'
            Write-Host '  [a] after'
            Write-Host '  [回车] after'
            $ans = Read-Host '选择'
            if ($ans -eq 'b') { $snapshotTag = 'before' } else { $snapshotTag = 'after' }
        }
    }

    Invoke-Snapshot -SnapshotTag $snapshotTag
}

if (-not $NoPause) {
    Write-Host ''
    Write-Host '按回车键退出...' -NoNewline
    [void](Read-Host)
}
