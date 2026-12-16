# ================================================================
#  Atlas Settings engine
#
#  Loads every domain table, validates it, and applies settings.
#  One entry point for the whole playbook: install time, yml actions
#  and the interactive menu all go through Set-AtlasSetting.
#
#  Table format (per setting):
#    Group     - menu category
#    Label     - display name
#    Modes     - allowed values, PascalCase
#    Default   - value applied at install time, must be inside Modes
#    AutoApply - required, true = run during playbook install
#    Detect    - optional scriptblock, returns one of Modes or $null
#    Registry  - optional hashtable, mode name -> array of entries
#    Apply     - optional scriptblock, for anything Registry cannot do
#
#  Registry entry format (one entry per line, fixed field order):
#    @{ Path = 'HKLM:\...'; Name = 'ValueName'; Value = 1; Type = 'DWord' }
#    @{ Path = 'HKLM:\...'; Name = '(默认)'; Value = '...'; Type = 'String' }
#    @{ Path = 'HKLM:\...'; Name = 'ValueName'; Remove = $true }
#    @{ Path = 'HKLM:\...'; Remove = $true }
# ================================================================

$script:All = @{}
$script:LogFile = Join-Path ([Environment]::GetFolderPath('Windows')) 'Logs\Atlas\settings.log'

# Domain files are dot-sourced by name on purpose: the playbook change
# checker resolves reachability by file name, a directory listing hides it.
$script:DomainFiles = @(
    'Interface.ps1',
    'ContextMenus.ps1',
    'General.ps1',
    'Advanced.ps1',
    'Security.ps1'
)

foreach ($fileName in $script:DomainFiles) {
    $filePath = Join-Path $PSScriptRoot ('Domains\' + $fileName)
    if (-not (Test-Path -LiteralPath $filePath)) {
        throw "Domain file missing: $fileName"
    }

    $table = (. $filePath | Where-Object { $_ -is [hashtable] } | Select-Object -Last 1)
    if (-not $table) {
        throw "Domain file returned no hashtable: $fileName"
    }

    foreach ($name in $table.Keys) {
        if ($script:All.ContainsKey($name)) {
            throw "Duplicate setting name: $name"
        }
        $script:All[$name] = $table[$name]
    }
}

# ----------------------------------------------------------------
#  Validation - runs once at import, so a typo fails immediately
# ----------------------------------------------------------------

foreach ($name in $script:All.Keys) {
    $s = $script:All[$name]

    if (-not $s.Group) { throw "${name}: Group is required" }
    if (-not $s.Label) { throw "${name}: Label is required" }
    if ($null -eq $s.AutoApply) { throw "${name}: AutoApply is required (true or false)" }
    if (-not $s.Modes) { throw "${name}: Modes is required" }
    if (-not $s.Default) { throw "${name}: Default is required" }
    if ($s.Modes -notcontains $s.Default) {
        throw "${name}: Default '$($s.Default)' is not in Modes ($($s.Modes -join ', '))"
    }

    if ($s.Registry) {
        foreach ($mode in $s.Modes) {
            if (-not $s.Registry.ContainsKey($mode)) {
                throw "${name}: Registry has no entry for mode '$mode'"
            }
        }
        foreach ($mode in $s.Registry.Keys) {
            if ($s.Modes -notcontains $mode) {
                throw "${name}: Registry contains unknown mode '$mode'"
            }
            foreach ($entry in $s.Registry[$mode]) {
                if (-not $entry.Path) { throw "${name}: Registry entry without Path (mode '$mode')" }
                if (-not $entry.Name -and -not ($entry.ContainsKey('Remove') -and $entry.Remove)) { throw "${name}: Registry entry without Name (mode '$mode')" }
            }
        }
    }
    elseif (-not $s.Apply) {
        throw "${name}: needs either Registry or Apply"
    }
}

# ----------------------------------------------------------------
#  Logging
# ----------------------------------------------------------------

function Write-AtlasLog {
    param(
        [Parameter(Mandatory)][string] $Message,
        [ValidateSet('INFO', 'WARN', 'ERROR')][string] $Level = 'INFO'
    )

    $line = '{0:yyyy-MM-dd HH:mm:ss} [{1}] {2}' -f (Get-Date), $Level, $Message
    $dir = Split-Path -Parent $script:LogFile
    if (-not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    try {
        Add-Content -LiteralPath $script:LogFile -Value $line -Encoding UTF8
    } catch {
        # Logging must never break a setting.
    }

    if ($Level -eq 'ERROR') {
        Write-Error $Message -ErrorAction Continue
    } elseif ($Level -eq 'WARN') {
        Write-Warning $Message
    } else {
        Write-Host $Message
    }
}

# ----------------------------------------------------------------
#  Query
# ----------------------------------------------------------------

function Get-AtlasGroup {
    $groups = @()
    foreach ($name in $script:All.Keys) {
        $groups += $script:All[$name].Group
    }
    return ($groups | Sort-Object -Unique)
}

function Get-AtlasSetting {
    param([string] $Group)

    foreach ($name in ($script:All.Keys | Sort-Object)) {
        $s = $script:All[$name]
        if ($Group -and $s.Group -ne $Group) { continue }

        [pscustomobject]@{
            Name       = $name
            Group      = $s.Group
            Label      = $s.Label
            Description = $s.Description
            Modes      = $s.Modes
            ModesText  = ($s.Modes -join ' / ')
            Default    = $s.Default
            AutoApply  = [bool] $s.AutoApply
            HasDetect  = [bool] $s.Detect
        }
    }
}

function Get-AtlasSettingState {
    param([Parameter(Mandatory)][string] $Name)

    if (-not $script:All.ContainsKey($Name)) { return $null }
    $s = $script:All[$Name]
    if (-not $s.Detect) { return $null }

    try {
        $value = & $s.Detect
    } catch {
        return $null
    }

    if ($value -and ($s.Modes -contains $value)) { return $value }
    return $null
}

# ----------------------------------------------------------------
#  Apply
# ----------------------------------------------------------------

function Invoke-AtlasRegistryEntry {
    param([Parameter(Mandatory)] $Entry)

    $isDefault = ("$($Entry.Name)" -eq '(默认)')

    if ($Entry.ContainsKey('Remove') -and $Entry.Remove) {
        if ($isDefault) {
            if (Test-Path -LiteralPath $Entry.Path) {
                Set-Item -LiteralPath $Entry.Path -Value $null -Force -ErrorAction SilentlyContinue
            }
        } elseif ($Entry.Name) {
            Remove-ItemProperty -LiteralPath $Entry.Path -Name $Entry.Name -ErrorAction SilentlyContinue
        } else {
            Remove-Item -LiteralPath $Entry.Path -Recurse -Force -ErrorAction SilentlyContinue
        }
        return
    }

    if (-not (Test-Path -LiteralPath $Entry.Path)) {
        New-Item -Path $Entry.Path -Force | Out-Null
    }
    if ($isDefault) {
        Set-Item -LiteralPath $Entry.Path -Value $Entry.Value -Force
        return
    }
    $params = @{
        LiteralPath = $Entry.Path
        Name        = $Entry.Name
        Value       = $Entry.Value
        Force       = $true
    }
    if ($Entry.Type) { $params.PropertyType = $Entry.Type }
    New-ItemProperty @params | Out-Null
}

function Set-AtlasRegistryValue {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position = 0)][string] $Path,
        [Parameter(Position = 1)][string] $Name,
        [Parameter(Position = 2)] $Value,
        [string] $Type,
        [switch] $Force
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }

    if ([string]::IsNullOrEmpty($Name)) {
        Set-Item -Path $Path -Value $Value -Force
        return
    }

    if (-not $PSBoundParameters.ContainsKey('Type')) {
        if ($Value -is [int] -or $Value -is [long] -or $Value -is [uint32]) { $Type = 'DWord' }
        elseif ($Value -is [array]) { $Type = 'MultiString' }
        else { $Type = 'String' }
    }

    $kind = switch ($Type.ToLowerInvariant()) {
        'string'       { 'String' }
        'dword'        { 'DWord' }
        'qword'        { 'QWord' }
        'expandstring' { 'ExpandString' }
        'multistring'  { 'MultiString' }
        'binary'       { 'Binary' }
        'none'         { 'None' }
        default        { 'String' }
    }

    New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $kind -Force | Out-Null
}

function Set-AtlasSetting {
    param(
        [Parameter(Position = 0)][string] $Name,
        [Parameter(Position = 1)][string] $Mode
    )

    if ([string]::IsNullOrWhiteSpace($Name)) { throw 'Set-AtlasSetting: 缺少 -Name' }
    if ([string]::IsNullOrWhiteSpace($Mode)) { throw 'Set-AtlasSetting: 缺少 -Mode' }
    if (-not $script:All.ContainsKey($Name)) {
        throw "Unknown setting: $Name"
    }

    $s = $script:All[$Name]
    if ($s.Modes -notcontains $Mode) {
        throw "Invalid -Mode '$Mode' for '$Name'. Valid: $($s.Modes -join ', ')"
    }

    $before = Get-AtlasSettingState -Name $Name
    if (-not $before) { $before = 'unknown' }

    try {
        if ($s.Registry -and $s.Registry.ContainsKey($Mode)) {
            foreach ($entry in $s.Registry[$Mode]) {
                Invoke-AtlasRegistryEntry -Entry $entry
            }
        }
        if ($s.Apply) {
            & $s.Apply $Mode
        }
    } catch {
        Write-AtlasLog -Level ERROR -Message "${Name}: $($_.Exception.Message)"
        throw
    }

    $detected = Get-AtlasSettingState -Name $Name
    $after = $Mode
    if ($detected) { $after = $detected }
    Write-AtlasLog -Message "${Name}: $before -> $after ($Mode)"
}

function Update-AtlasShell {
    param([Parameter(Position = 0)][string] $Setting)

    if ([string]::IsNullOrWhiteSpace($Setting)) { throw 'Update-AtlasShell: 缺少 -Setting' }

    switch ($Setting) {
        'WebSearch' {
            Stop-Process -Name SearchHost -Force -ErrorAction SilentlyContinue
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Process explorer.exe -ErrorAction SilentlyContinue
        }
        'RecentItems' {
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Stop-Process -Name SettingsApp -Force -ErrorAction SilentlyContinue
            Start-Process explorer.exe -ErrorAction SilentlyContinue
        }
        'Defaults' {
            Stop-Process -Name SearchHost -Force -ErrorAction SilentlyContinue
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
            Start-Process explorer.exe -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-AtlasDefaults {
    $failed = 0
    foreach ($name in ($script:All.Keys | Sort-Object)) {
        $s = $script:All[$name]
        if (-not $s.AutoApply) { continue }

        try {
            Set-AtlasSetting -Name $name -Mode $s.Default
        } catch {
            $failed++
        }
    }

    if ($failed -gt 0) {
        Write-AtlasLog -Level ERROR -Message "Invoke-AtlasDefaults finished with $failed failure(s)"
    }
    return $failed
}

Export-ModuleMember -Function Write-AtlasLog, Get-AtlasGroup, Get-AtlasSetting, Get-AtlasSettingState, Set-AtlasSetting, Update-AtlasShell, Invoke-AtlasDefaults
