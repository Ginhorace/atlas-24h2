# ================================================================
#  准备工具链 + 构建 CBS 组件包（Z-Atlas-*.cab）
#
#  「一次性准备工具链」与「日常构建 CAB」合并为同一个入口。
#
#  用法：
#      .\构建CBS组件包.ps1 -s                      # 只准备工具链（首次 / 换机器）
#      .\构建CBS组件包.ps1 -s -f                   # 强制重新下载
#      .\构建CBS组件包.ps1 -a                      # 构建全部 Atlas-*.yaml
#      .\构建CBS组件包.ps1 -c Atlas-Defender-Remover.yaml
#      .\构建CBS组件包.ps1                         # 无参数：工具链缺失则询问是否准备，否则列出可用配置
#
#  参数简写：
#      -s Setup / -p Proxy / -f Force / -c Config / -a All
#      -t Thumbprint / -nc NoCopy / -n NoPause
#
#  说明：
#    1. 构建会写机器证书存储并用 signtool /sm 签名，需要管理员权限，脚本会自动
#       请求提权；-s 只下载解压，不需要管理员。
#    2. 工具链目录 _toolchain（仓库根，已被 .gitignore 排除）：
#         python\   Python 3.12 embeddable + PyYAML（免安装）
#         sdk\      makecat.exe / signtool.exe / makecab.exe（NuGet SDK BuildTools）
#         sxsc\     Atlas-OS/sxsc 的 sxsc.py + havesxs.py
#    3. 构建 src\sxsc 下的 CBS 组件包：Z-Atlas-NoTelemetry（移除遥测组件）
#       与 Z-Atlas-Defender-Remover（移除 Defender/SmartScreen 组件），
#       每个配置各含 amd64 / arm64 两份。产物覆盖
#       src\playbook\Executables\Packages 下的同名 CAB。
#    4. 生成的 CAB 用自签证书签名（Subject 伪装成 Microsoft，EKU 为
#       Windows System Component Verification），Atlas 的 packageInstall.ps1
#       只校验这个 EKU 并用 Add-WindowsPackage -IgnoreCheck 安装。
#    5. 网络：先直连，10 秒内没响应再走代理（默认本机 Clash 127.0.0.1:7890）。
# ================================================================

param(
    [Alias('s')][switch]$Setup,
    [Alias('p')][string]$Proxy = 'http://127.0.0.1:7890',
    [Alias('f')][switch]$Force,
    [Alias('c')][string[]]$Config,
    [Alias('a')][switch]$All,
    [Alias('t')][string]$Thumbprint,
    [Alias('nc')][switch]$NoCopy,
    [Alias('n')][switch]$NoPause
)

$ErrorActionPreference = 'Stop'

# ---------------- 路径 ----------------
$scriptDir    = $PSScriptRoot
$repoRoot     = Split-Path -Parent $scriptDir
$configDir    = Join-Path $repoRoot 'src\sxsc'
$playbookRoot = Join-Path $repoRoot 'src\playbook'
$packagesDir  = Join-Path $playbookRoot 'Executables\Packages'
$toolchain    = Join-Path $repoRoot '_toolchain'
$download     = Join-Path $toolchain '_download'
$pyDir        = Join-Path $toolchain 'python'
$pythonExe    = Join-Path $pyDir 'python.exe'
$sdkDir       = Join-Path $toolchain 'sdk'
$sxscDir      = Join-Path $toolchain 'sxsc'
$workRoot     = Join-Path $toolchain '_work'

function Wait-Exit {
    if (-not $NoPause) { Read-Host '按回车键退出' }
}

# ---------------- 工具链检查 ----------------
function Get-ToolchainMissing {
    $missing = @()
    if (-not (Test-Path $pythonExe)) { $missing += 'python' }
    if (-not (Test-Path (Join-Path $sdkDir 'makecat.exe'))) { $missing += 'makecat.exe' }
    if (-not (Test-Path (Join-Path $sdkDir 'signtool.exe'))) { $missing += 'signtool.exe' }
    if (-not (Test-Path (Join-Path $sxscDir 'sxsc.py'))) { $missing += 'sxsc.py' }
    return $missing
}

# ---------------- 下载 ----------------
function Get-RemoteFile {
    param([string]$Url, [string]$OutFile)
    if ((Test-Path $OutFile) -and -not $Force -and (Get-Item $OutFile).Length -gt 0) {
        Write-Host ("  已存在，跳过：" + (Split-Path $OutFile -Leaf)) -ForegroundColor DarkGray
        return
    }
    New-Item -ItemType Directory -Path (Split-Path $OutFile -Parent) -Force | Out-Null
    Write-Host ("  下载：" + (Split-Path $OutFile -Leaf)) -ForegroundColor DarkGray
    & curl.exe -sS -L --max-time 10 -o $OutFile $Url 2>$null
    $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $OutFile) -and ((Get-Item $OutFile).Length -gt 0)
    if (-not $ok) {
        Write-Host '    直连失败，改用代理 ...' -ForegroundColor DarkGray
        Remove-Item $OutFile -Force -ErrorAction SilentlyContinue
        & curl.exe -sS -L --max-time 300 -x $Proxy -o $OutFile $Url
        $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $OutFile) -and ((Get-Item $OutFile).Length -gt 0)
    }
    if (-not $ok) { throw ("下载失败：" + $Url) }
}

function Get-RemoteText {
    param([string]$Url)
    $tmp = Join-Path $download 'response.txt'
    Remove-Item $tmp -Force -ErrorAction SilentlyContinue
    & curl.exe -sS -L --max-time 10 -o $tmp $Url 2>$null
    $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $tmp) -and ((Get-Item $tmp).Length -gt 0)
    if (-not $ok) {
        Remove-Item $tmp -Force -ErrorAction SilentlyContinue
        & curl.exe -sS -L --max-time 30 -x $Proxy -o $tmp $Url
        $ok = ($LASTEXITCODE -eq 0) -and (Test-Path $tmp) -and ((Get-Item $tmp).Length -gt 0)
    }
    if (-not $ok) { throw ("请求失败：" + $Url) }
    return [System.IO.File]::ReadAllText($tmp, [System.Text.Encoding]::UTF8)
}

function Expand-Clean {
    param([string]$Zip, [string]$Dest)
    if (Test-Path $Dest) { Remove-Item $Dest -Recurse -Force }
    New-Item -ItemType Directory $Dest -Force | Out-Null
    Expand-Archive -Path $Zip -DestinationPath $Dest -Force
}

# ---------------- 工具链安装 ----------------
function Install-Toolchain {
    Write-Host ''
    Write-Host '============================================================' -ForegroundColor Cyan
    Write-Host '  准备组件包构建工具链' -ForegroundColor Cyan
    Write-Host ("  目标目录: " + $toolchain) -ForegroundColor DarkGray
    Write-Host '============================================================' -ForegroundColor Cyan

    foreach ($d in @($toolchain, $download, $pyDir, $sdkDir, $sxscDir)) {
        if (-not (Test-Path $d)) { New-Item -ItemType Directory $d -Force | Out-Null }
    }

    # ---------------- 1. Python (embeddable) ----------------
    Write-Host ''
    Write-Host '[1/4] Python 3.12 embeddable' -ForegroundColor Cyan
    $pyZip = Join-Path $download 'python-3.12.10-embed-amd64.zip'
    Get-RemoteFile 'https://www.python.org/ftp/python/3.12.10/python-3.12.10-embed-amd64.zip' $pyZip
    if ($Force -or -not (Test-Path $pythonExe)) {
        Expand-Clean $pyZip $pyDir
    }
    # 让 sys.path 能找到 Lib\site-packages
    $pth = Join-Path $pyDir 'python312._pth'
    if (Test-Path $pth) {
        $lines = @([System.IO.File]::ReadAllLines($pth, [System.Text.Encoding]::UTF8))
        if ($lines -notcontains 'Lib\site-packages') {
            $lines += 'Lib\site-packages'
            [System.IO.File]::WriteAllLines($pth, $lines, (New-Object System.Text.UTF8Encoding($false)))
            Write-Host '  已把 Lib\site-packages 加入 python312._pth' -ForegroundColor DarkGray
        }
    }

    # ---------------- 2. PyYAML ----------------
    Write-Host ''
    Write-Host '[2/4] PyYAML' -ForegroundColor Cyan
    $meta = Get-RemoteText 'https://pypi.org/pypi/PyYAML/6.0.2/json' | ConvertFrom-Json
    $wheel = $meta.urls | Where-Object { $_.filename -like '*cp312*win_amd64.whl' } | Select-Object -First 1
    if (-not $wheel) { throw '未找到 PyYAML 的 cp312 win_amd64 wheel' }
    $wheelFile = Join-Path $download $wheel.filename
    Get-RemoteFile $wheel.url $wheelFile
    $wheelExtract = Join-Path $download 'pyyaml-wheel'
    if ($Force -or -not (Test-Path (Join-Path $wheelExtract 'yaml'))) {
        Expand-Clean $wheelFile $wheelExtract
    }
    $sitePkgs = Join-Path $pyDir 'Lib\site-packages'
    if (-not (Test-Path $sitePkgs)) { New-Item -ItemType Directory $sitePkgs -Force | Out-Null }
    Copy-Item (Join-Path $wheelExtract 'yaml')  $sitePkgs -Recurse -Force
    Copy-Item (Join-Path $wheelExtract '_yaml') $sitePkgs -Recurse -Force

    # ---------------- 3. Windows SDK BuildTools ----------------
    Write-Host ''
    Write-Host '[3/4] makecat / signtool (SDK BuildTools)' -ForegroundColor Cyan
    $sdkNupkg = Join-Path $download 'Microsoft.Windows.SDK.BuildTools.nupkg'
    Get-RemoteFile 'https://www.nuget.org/api/v2/package/Microsoft.Windows.SDK.BuildTools' $sdkNupkg
    $sdkExtract = Join-Path $download 'sdk-buildtools'
    if ($Force -or -not (Test-Path (Join-Path $sdkExtract 'bin'))) {
        Expand-Clean $sdkNupkg $sdkExtract
    }
    foreach ($exe in @('makecat.exe', 'signtool.exe')) {
        $found = Get-ChildItem $sdkExtract -Recurse -Filter $exe -File |
                 Where-Object { $_.FullName -match '\\x64\\' } | Select-Object -First 1
        if (-not $found) { throw ("SDK BuildTools 里没找到 " + $exe) }
        Copy-Item $found.FullName $sdkDir -Force
        Write-Host ("  {0} <- {1}" -f $exe, $found.FullName) -ForegroundColor DarkGray
    }
    Copy-Item 'C:\Windows\System32\makecab.exe' $sdkDir -Force

    # ---------------- 4. sxsc ----------------
    Write-Host ''
    Write-Host '[4/4] sxsc (Atlas-OS fork)' -ForegroundColor Cyan
    $sxscZip = Join-Path $download 'sxsc-master.zip'
    Get-RemoteFile 'https://github.com/Atlas-OS/sxsc/archive/refs/heads/master.zip' $sxscZip
    $sxscExtract = Join-Path $download 'sxsc-master'
    $sxscPyFound = Get-ChildItem $sxscExtract -Recurse -Filter 'sxsc.py' -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($Force -or -not $sxscPyFound) {
        Expand-Clean $sxscZip $sxscExtract
        $sxscPyFound = Get-ChildItem $sxscExtract -Recurse -Filter 'sxsc.py' -File -ErrorAction SilentlyContinue | Select-Object -First 1
    }
    if (-not $sxscPyFound) { throw 'sxsc 压缩包里没找到 sxsc.py' }
    # GitHub 的 zip 解压后多一层同名目录，按实际位置取同级文件
    $sxscSrcDir = Split-Path $sxscPyFound.FullName -Parent
    foreach ($f in @('sxsc.py', 'havesxs.py')) {
        $src = Join-Path $sxscSrcDir $f
        if (Test-Path $src) { Copy-Item $src $sxscDir -Force }
    }

    # ---------------- 校验 ----------------
    Write-Host ''
    Write-Host '校验：' -ForegroundColor Cyan
    $ver = & $pythonExe -c "import sys, yaml; print('python ' + sys.version.split()[0] + ' / pyyaml ' + yaml.__version__)"
    if ($LASTEXITCODE -ne 0) { throw 'Python 或 PyYAML 不可用' }
    Write-Host ("  " + $ver) -ForegroundColor Green
    foreach ($exe in @('makecat.exe', 'signtool.exe', 'makecab.exe')) {
        $p = Join-Path $sdkDir $exe
        if (-not (Test-Path $p)) { throw ("缺少 " + $exe) }
        Write-Host ("  " + $exe) -ForegroundColor Green
    }
    if (-not (Test-Path (Join-Path $sxscDir 'sxsc.py'))) { throw '缺少 sxsc.py' }
    Write-Host '  sxsc.py' -ForegroundColor Green
    Write-Host ''
    Write-Host '工具链就绪。' -ForegroundColor Green
}

# ================= 主流程 =================

if ($Setup -and ($All -or $Config)) {
    Write-Host ''
    Write-Host '[x] -s 只准备工具链，不能和 -a / -c 同时使用。' -ForegroundColor Red
    Wait-Exit
    exit 1
}

# 无参数：工具链缺失则询问准备，否则列出可用配置
if (-not $Setup -and -not $All -and -not $Config) {
    $missing = @(Get-ToolchainMissing)
    if ($missing.Count -gt 0) {
        Write-Host ''
        Write-Host ('[!] 工具链不完整：' + ($missing -join ', ')) -ForegroundColor Yellow
        $ans = Read-Host '现在下载并准备工具链？[Y/n]'
        if ($ans -match '^[nN]') { Wait-Exit; exit 1 }
        $Setup = $true
    } else {
        $yamlAll = @(Get-ChildItem $configDir -Filter 'Atlas-*.yaml' | Sort-Object Name)
        Write-Host ''
        Write-Host '请用 -c <yaml> 指定要构建的配置，或用 -a 构建全部。可用配置：' -ForegroundColor Yellow
        foreach ($y in $yamlAll) { Write-Host ('    ' + $y.Name) -ForegroundColor DarkGray }
        Write-Host '  工具链已就绪（-s 可重新准备）。' -ForegroundColor DarkGray
        Wait-Exit
        exit 0
    }
}

# 只准备工具链：不需要管理员
if ($Setup) {
    try {
        Install-Toolchain
    } catch {
        Write-Host ''
        Write-Host ('[x] ' + $_.Exception.Message) -ForegroundColor Red
        Write-Host '    下载失败时检查网络或代理端口（-p 可改）。' -ForegroundColor Yellow
        Wait-Exit
        exit 1
    }
    Wait-Exit
    exit 0
}

# ---------------- 自提权（仅构建需要） ----------------
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host ''
    Write-Host '[!] 构建需要管理员权限（写证书存储 + 签名），正在请求提权 ...' -ForegroundColor Yellow
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $PSCommandPath + '"'))
    if ($Proxy) { $argList += @('-Proxy', ('"' + $Proxy + '"')) }
    if ($Force) { $argList += '-Force' }
    if ($Config) { foreach ($c in $Config) { $argList += @('-Config', ('"' + $c + '"')) } }
    if ($All) { $argList += '-All' }
    if ($Thumbprint) { $argList += @('-Thumbprint', ('"' + $Thumbprint + '"')) }
    if ($NoCopy) { $argList += '-NoCopy' }
    try {
        Start-Process -FilePath (Get-Process -Id $PID).Path -Verb RunAs -ArgumentList $argList
    } catch {
        Write-Host '[x] 提权被取消。' -ForegroundColor Red
        Read-Host '按回车键退出'
    }
    exit
}

# ---------------- 构建前检查 ----------------
$missing = @(Get-ToolchainMissing)
if ($missing.Count -gt 0) {
    Write-Host ''
    Write-Host ('[!] 工具链不完整：' + ($missing -join ', ')) -ForegroundColor Yellow
    $ans = Read-Host '现在下载并准备工具链？[Y/n]'
    if ($ans -match '^[nN]') { Wait-Exit; exit 1 }
    try {
        Install-Toolchain
    } catch {
        Write-Host ''
        Write-Host ('[x] ' + $_.Exception.Message) -ForegroundColor Red
        Write-Host '    下载失败时检查网络或代理端口（-p 可改）。' -ForegroundColor Yellow
        Wait-Exit
        exit 1
    }
    $missing = @(Get-ToolchainMissing)
    if ($missing.Count -gt 0) {
        Write-Host ''
        Write-Host ('[x] 工具链仍不完整：' + ($missing -join ', ')) -ForegroundColor Red
        Wait-Exit
        exit 1
    }
}
if (-not (Test-Path $packagesDir)) {
    Write-Host ''
    Write-Host ('[x] 找不到产物目录：' + $packagesDir) -ForegroundColor Red
    Wait-Exit
    exit 1
}

# ---------------- 选配置 ----------------
$yamlAll = @(Get-ChildItem $configDir -Filter 'Atlas-*.yaml' | Sort-Object Name)
if ($All) {
    $configs = $yamlAll
} elseif ($Config) {
    $configs = @()
    foreach ($c in $Config) {
        $f = if (Test-Path $c) { Get-Item $c } else { Get-Item (Join-Path $configDir $c) -ErrorAction SilentlyContinue }
        if (-not $f) {
            Write-Host ("[x] 找不到配置：{0}" -f $c) -ForegroundColor Red
            Wait-Exit
            exit 1
        }
        $configs += $f
    }
} else {
    Write-Host '请用 -c <yaml> 指定要构建的配置，或用 -a 构建全部。可用配置：' -ForegroundColor Yellow
    foreach ($y in $yamlAll) { Write-Host ('    ' + $y.Name) -ForegroundColor DarkGray }
    Wait-Exit
    exit 1
}

# ---------------- 签名证书 ----------------
$cert = $null
if ($Thumbprint) {
    $cert = Get-Item ("Cert:\LocalMachine\My\" + $Thumbprint) -ErrorAction SilentlyContinue
    if (-not $cert) {
        Write-Host ("[x] 证书未找到：{0}" -f $Thumbprint) -ForegroundColor Red
        Wait-Exit
        exit 1
    }
} else {
    # 复用已有的同用途证书，避免每跑一次就多一张
    $cert = Get-ChildItem Cert:\LocalMachine\My | Where-Object {
        $_.Subject -like 'CN=Microsoft Windows*' -and ($_.Extensions.EnhancedKeyUsages.Value -contains '1.3.6.1.4.1.311.10.3.6')
    } | Sort-Object NotAfter -Descending | Select-Object -First 1
}
if (-not $cert) {
    Write-Host '  未找到可用证书，创建一张自签证书（仅用于本机签名）...' -ForegroundColor DarkGray
    $cert = New-SelfSignedCertificate @{
        Type              = 'Custom'
        Subject           = 'CN=Microsoft Windows, O=Microsoft Corporation, L=Redmond, S=Washington, C=US'
        TextExtension     = @(
            '2.5.29.37={text}1.3.6.1.4.1.311.10.3.6',
            '2.5.29.19={text}false',
            '2.5.29.17={text}DirectoryName=SERIALNUMBER="229879+500176",OU=Microsoft Ireland Operations Limited'
        )
        KeyUsage          = 'None'
        KeyAlgorithm      = 'RSA'
        KeyLength         = 2048
        NotAfter          = (Get-Date).AddMonths(9999)
        CertStoreLocation = 'Cert:\LocalMachine\My'
    }
}

Write-Host ''
Write-Host '============================================================' -ForegroundColor Cyan
Write-Host '  构建 CBS 组件包' -ForegroundColor Cyan
Write-Host ("  证书: {0}" -f $cert.Thumbprint) -ForegroundColor DarkGray
Write-Host ("  配置: {0}" -f (($configs | ForEach-Object { $_.Name }) -join ', ')) -ForegroundColor DarkGray
Write-Host '============================================================' -ForegroundColor Cyan

# ---------------- 构建 ----------------
$env:PATH = "$sdkDir;$env:PATH"
if (-not (Test-Path $workRoot)) { New-Item -ItemType Directory $workRoot -Force | Out-Null }

$results = @()

foreach ($cfgFile in $configs) {
    $name = [System.IO.Path]::GetFileNameWithoutExtension($cfgFile.Name)
    $work = Join-Path $workRoot $name
    if (Test-Path $work) { Remove-Item $work -Recurse -Force }
    New-Item -ItemType Directory $work -Force | Out-Null

    Write-Host ''
    Write-Host ("--- {0} ---" -f $name) -ForegroundColor Cyan

    Copy-Item (Join-Path $sxscDir 'sxsc.py')   $work -Force
    Copy-Item (Join-Path $sxscDir 'havesxs.py') $work -Force
    Copy-Item (Join-Path $sxscDir 'build.ps1') $work -Force
    Copy-Item $cfgFile.FullName (Join-Path $work 'cfg.yaml') -Force
    New-Item -ItemType Directory (Join-Path $work 'bin') -Force | Out-Null

    Push-Location $work
    try {
        # 1. 生成 SxS 清单 / update.mum / files.txt / update.cdf / start-build.ps1
        & $pythonExe -c "import sys; sys.path.insert(0, '.'); exec(open('sxsc.py', encoding='utf-8').read())"
        if ($LASTEXITCODE -ne 0) { throw "sxsc.py 失败（退出码 $LASTEXITCODE）" }

        # 2. 从 cfg.yaml 拿包名，拼出 CAB 文件名（与 sxsc 的命名规则一致）
        $cfgText = [System.IO.File]::ReadAllText((Join-Path $work 'cfg.yaml'), [System.Text.Encoding]::UTF8)
        $packageName = ([regex]::Match($cfgText, '(?m)^package:\s*(\S+)')).Groups[1].Value.Trim("'").Trim('"')
        $targetArch  = ([regex]::Match($cfgText, '(?m)^target_arch:\s*(\S+)')).Groups[1].Value.Trim("'").Trim('"')
        $pkgVersion  = ([regex]::Match($cfgText, '(?m)^version:\s*(\S+)')).Groups[1].Value.Trim("'").Trim('"')
        if (-not $packageName -or -not $targetArch -or -not $pkgVersion) { throw 'cfg.yaml 缺少 package / target_arch / version' }
        $cabName = '{0}31bf3856ad364e35{1}{2}.cab' -f $packageName, $targetArch, $pkgVersion

        # 3. makecat -> 签 CAT -> makecab -> 签 CAB
        #    等价于 sxsc 的 build.ps1，但不再依赖 Windows Kits 是否安装
        & makecat.exe update.cdf | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'makecat 失败' }
        & signtool.exe sign /sm /uw /sha1 $cert.Thumbprint /fd SHA256 update.cat | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'signtool 签 CAT 失败' }
        & makecab.exe /d "CabinetName1=$cabName" /f files.txt | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'makecab 失败' }
        Remove-Item 'setup.inf', 'setup.rpt' -Force -ErrorAction SilentlyContinue

        $cabPath = Join-Path $work ('disk1\' + $cabName)
        if (-not (Test-Path $cabPath)) { $cabPath = (Get-ChildItem $work -Filter '*.cab' -Recurse -File | Select-Object -First 1).FullName }
        if (-not $cabPath) { throw '未生成 CAB' }
        & signtool.exe sign /sm /uw /sha1 $cert.Thumbprint /fd SHA256 $cabPath | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'signtool 签 CAB 失败' }

        $cab = Get-Item $cabPath

        $sha = (Get-FileHash $cab.FullName -Algorithm SHA256).Hash
        Write-Host ("  CAB  : {0}" -f $cab.Name) -ForegroundColor Green
        Write-Host ("  大小 : {0} 字节" -f $cab.Length) -ForegroundColor DarkGray
        Write-Host ("  SHA  : {0}" -f $sha) -ForegroundColor DarkGray

        $copied = $false
        if (-not $NoCopy) {
            Copy-Item $cab.FullName (Join-Path $packagesDir $cab.Name) -Force
            Write-Host ("  已覆盖：{0}" -f (Join-Path $packagesDir $cab.Name)) -ForegroundColor Green
            $copied = $true
        }

        $results += [pscustomobject]@{
            Config = $name; Cab = $cab.Name; Size = $cab.Length; SHA256 = $sha; Copied = $copied
        }
    } catch {
        Write-Host ("  [x] {0}" -f $_.Exception.Message) -ForegroundColor Red
        $results += [pscustomobject]@{
            Config = $name; Cab = ''; Size = 0; SHA256 = ''; Copied = $false
        }
    } finally {
        Pop-Location
        if (Test-Path $work) { Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

Write-Host ''
Write-Host '============================================================' -ForegroundColor Cyan
$ok = @($results | Where-Object { $_.Cab }).Count
Write-Host ("  完成：{0}/{1}" -f $ok, $results.Count) -ForegroundColor Cyan
$results | Format-Table -AutoSize Config, Cab, Size, Copied | Out-String -Width 160 | Write-Host
Write-Host '  记得同步 Packages 的 SHA256 登记与打包。' -ForegroundColor DarkGray

Wait-Exit
