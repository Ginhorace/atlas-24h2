# ================================================================
#  Atlas Tools - manual entry point for stateless, high-risk actions.
#
#  These are NOT settings (no Modes / no Detect). They run once with a
#  confirmation prompt and are never called during the playbook install.
# ================================================================

#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    exit
}

function Confirm-AtlasAction {
    param([string] $Message)
    Write-Host ''
    Write-Host "  $Message" -ForegroundColor Yellow
    $answer = Read-Host '  Continue? [y/N]'
    return ($answer -eq 'y' -or $answer -eq 'Y')
}

function Show-AtlasTools {
    param([string] $Title, [string[]] $Items)
    while ($true) {
        Clear-Host
        Write-Host ''
        Write-Host "  $Title" -ForegroundColor Cyan
        Write-Host ('  ' + ('-' * $Title.Length)) -ForegroundColor DarkCyan
        Write-Host ''
        for ($i = 0; $i -lt $Items.Count; $i++) {
            Write-Host ('  {0,2}) {1}' -f ($i + 1), $Items[$i])
        }
        Write-Host ''
        Write-Host '   0) Back' -ForegroundColor DarkGray
        $selection = Read-Host '  Select'
        if ($selection -eq '0' -or $selection -eq 'q' -or $selection -eq '') { return -1 }
        $number = 0
        if ([int]::TryParse($selection, [ref] $number)) {
            if ($number -ge 1 -and $number -le $Items.Count) { return ($number - 1) }
        }
        Write-Host '  Invalid selection.' -ForegroundColor Yellow
        Start-Sleep -Milliseconds 700
    }
}

$troubleshoot = Join-Path $env:windir 'AtlasModules\Scripts\Troubleshooting'
$labels = @(
    'View current boot configuration',
    'Repair Windows components',
    'Reset services to defaults',
    'Reset network to Atlas default',
    'Reset network to Windows default',
    'Boot into Safe Mode',
    'Toggle Defender'
)

while ($true) {
    $index = Show-AtlasTools -Title 'Atlas Tools' -Items $labels
    if ($index -lt 0) { break }

    switch ($index) {
        0 { bcdedit /enum '{current}' | Out-Host; Read-Host '  Press Enter' }

        1 {
            if (Confirm-AtlasAction 'Run SFC and DISM RestoreHealth? This can take a while.') {
                & sfc.exe /scannow
                Start-Process -FilePath 'dism.exe' -ArgumentList '/Online','/Cleanup-Image','/RestoreHealth' -Wait -NoNewWindow
                Read-Host '  Press Enter'
            }
        }

        2 {
            if (Confirm-AtlasAction 'Reset services to defaults?') {
                & cmd.exe /c "call `"$troubleshoot\Set_Services_to_Defaults.cmd`" /silent"
                Read-Host '  Press Enter'
            }
        }

        3 {
            if (Confirm-AtlasAction 'Reset network to Atlas default?') {
                & cmd.exe /c "call `"$troubleshoot\Reset_Network_to_Atlas_Default.cmd`" /silent"
                Read-Host '  Press Enter'
            }
        }

        4 {
            if (Confirm-AtlasAction 'Reset network to Windows default?') {
                & cmd.exe /c "call `"$troubleshoot\Reset_Network_to_Windows_Default.cmd`" /silent"
                Read-Host '  Press Enter'
            }
        }

        5 {
            $modes = @('Normal boot', 'Safe Mode', 'Safe Mode with Networking', 'Safe Mode with Command Prompt')
            $mi = Show-AtlasTools -Title 'Safe Mode' -Items $modes
            if ($mi -lt 0) { break }
            if ($mi -eq 0) { bcdedit /deletevalue '{current}' safeboot }
            elseif ($mi -eq 1) { bcdedit /set '{current}' safeboot minimal }
            elseif ($mi -eq 2) { bcdedit /set '{current}' safeboot network }
            else { bcdedit /set '{current}' safeboot minimal; bcdedit /set '{current}' safebootalternateshell yes }
            if (Confirm-AtlasAction 'Restart now?') { shutdown.exe /r /t 0 }
            else { Read-Host '  Press Enter' }
        }

        6 {
            & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $env:windir 'AtlasModules\Scripts\ScriptWrappers\Toggle_Defender.ps1')
            Read-Host '  Press Enter'
        }
    }
}
