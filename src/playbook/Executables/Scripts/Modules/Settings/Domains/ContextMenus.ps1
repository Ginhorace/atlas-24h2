# Context menu domain - settings that live under "3. Interface Tweaks".
# Returns one hashtable; the engine merges and validates it.
# Registry entries inlined from the former Executables/Scripts/Registry .reg files.

@{

    TakeOwnership = @{
        Group     = 'Interface'
        Label       = '取得所有权右键菜单'
        Description = '移除或添加取得文件所有权的右键菜单。'
        Modes     = @('Removed', 'Added')
        Default   = 'Removed'
        AutoApply = $true
        Detect    = {
            if (Test-Path -LiteralPath 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas') { 'Added' } else { 'Removed' }
        }
        Registry  = @{
            'Removed' = @(
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\runas'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas'; Remove = $true }
            )
            'Added'   = @(
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\runas'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership'; Name = '(默认)'; Value = 'Take Ownership'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership'; Name = 'Extended'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership\command'; Name = '(默认)'; Value = 'PowerShell -windowstyle hidden -command "Start-Process cmd -ArgumentList ''/c takeown /f \"%1\" && icacls \"%1\" /grant *S-1-3-4:F /t /c /l & pause'' -Verb runAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\TakeOwnership\command'; Name = 'IsolatedCommand'; Value = 'PowerShell -windowstyle hidden -command "Start-Process cmd -ArgumentList ''/c takeown /f \"%1\" && icacls \"%1\" /grant *S-1-3-4:F /t /c /l & pause'' -Verb runAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership'; Name = '(默认)'; Value = 'Take Ownership'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership'; Name = 'AppliesTo'; Value = 'NOT (System.ItemPathDisplay:="C:\Users" OR System.ItemPathDisplay:="C:\ProgramData" OR System.ItemPathDisplay:="C:\Windows" OR System.ItemPathDisplay:="C:\Windows\System32" OR System.ItemPathDisplay:="C:\Program Files" OR System.ItemPathDisplay:="C:\Program Files (x86)")'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership'; Name = 'Extended'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership'; Name = 'Position'; Value = 'middle'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership\command'; Name = '(默认)'; Value = 'PowerShell -windowstyle hidden -command "$Y = ($null | choice).Substring(1,1); Start-Process cmd -ArgumentList (''/c takeown /f \"%1\" /r /d '' + $Y + '' && icacls \"%1\" /grant *S-1-3-4:F /t /c /l /q & pause'') -Verb runAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\TakeOwnership\command'; Name = 'IsolatedCommand'; Value = 'PowerShell -windowstyle hidden -command "$Y = ($null | choice).Substring(1,1); Start-Process cmd -ArgumentList (''/c takeown /f \"%1\" /r /d '' + $Y + '' && icacls \"%1\" /grant *S-1-3-4:F /t /c /l /q & pause'') -Verb runAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas'; Name = '(默认)'; Value = 'Take Ownership'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas'; Name = 'Extended'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas'; Name = 'Position'; Value = 'middle'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas'; Name = 'AppliesTo'; Value = 'NOT (System.ItemPathDisplay:="C:\")'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas\command'; Name = '(默认)'; Value = 'cmd.exe /c takeown /f "%1\" /r /d y && icacls "%1\" /grant *S-1-3-4:F /t /c & Pause'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\runas\command'; Name = 'IsolatedCommand'; Value = 'cmd.exe /c takeown /f "%1\" /r /d y && icacls "%1\" /grant *S-1-3-4:F /t /c & Pause'; Type = 'String' }
            )
        }
    }

    ContextMenuTerminals = @{
        Group     = 'Interface'
        Label       = '终端右键菜单'
        Description = '设置文件夹与背景右键菜单中的终端入口：移除、基础或带 Windows 终端。'
        Modes     = @('Removed', 'Basic', 'WithWindowsTerminal')
        Default   = 'Removed'
        AutoApply = $true
        Detect    = { $null }
        Registry  = @{
            'Removed' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{9F156763-7844-4DC4-B2B1-901F640F5155}'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Remove = $true }
                @{ Path = 'HKLM:\SOFTWARE\AtlasOS\ContextMenuTerminals'; Name = 'state'; Value = 3; Type = 'DWord' }
            )
            'Basic'   = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{9F156763-7844-4DC4-B2B1-901F640F5155}'; Remove = $true }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '10'; Value = 'function RunAsTI ($cmd,$arg) { $id=''RunAsTI''; $key="Registry::HKU\$(((whoami /user)-split'' '')[-1])\Volatile Environment"; $code=@'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '11'; Value = ' $I=[int32]; $M=$I.module.gettype("System.Runtime.Interop`Services.Mar`shal"); $P=$I.module.gettype("System.Int`Ptr"); $S=[string]'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '12'; Value = ' $D=@(); $T=@(); $DM=[AppDomain]::CurrentDomain."DefineDynami`cAssembly"(1,1)."DefineDynami`cModule"(1); $Z=[uintptr]::size '; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '13'; Value = ' 0..5|% {$D += $DM."Defin`eType"("AveYo_$_",1179913,[ValueType])}; $D += [uintptr]; 4..6|% {$D += $D[$_]."MakeByR`efType"()}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '14'; Value = ' $F=''kernel'',''advapi'',''advapi'', ($S,$S,$I,$I,$I,$I,$I,$S,$D[7],$D[8]), ([uintptr],$S,$I,$I,$D[9]),([uintptr],$S,$I,$I,[byte[]],$I)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '15'; Value = ' 0..2|% {$9=$D[0]."DefinePInvok`eMethod"((''CreateProcess'',''RegOpenKeyEx'',''RegSetValueEx'')[$_],$F[$_]+''32'',8214,1,$S,$F[$_+3],1,4)}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '16'; Value = ' $DF=($P,$I,$P),($I,$I,$I,$I,$P,$D[1]),($I,$S,$S,$S,$I,$I,$I,$I,$I,$I,$I,$I,[int16],[int16],$P,$P,$P,$P),($D[3],$P),($P,$P,$I,$I)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '17'; Value = ' 1..5|% {$k=$_; $n=1; $DF[$_-1]|% {$9=$D[$k]."Defin`eField"(''f'' + $n++, $_, 6)}}; 0..5|% {$T += $D[$_]."Creat`eType"()}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '18'; Value = ' 0..5|% {nv "A$_" ([Activator]::CreateInstance($T[$_])) -fo}; function F ($1,$2) {$T[0]."G`etMethod"($1).invoke(0,$2)}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '19'; Value = ' $TI=(whoami /groups)-like''*1-16-16384*''; $As=0; if(!$cmd) {$cmd=''control'';$arg=''admintools''}; if ($cmd-eq''This PC''){$cmd=''file:''}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '20'; Value = ' if (!$TI) {''TrustedInstaller'',''lsass'',''winlogon''|% {if (!$As) {$9=sc.exe start $_; $As=@(get-process -name $_ -ea 0|% {$_})[0]}}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '21'; Value = ' function M ($1,$2,$3) {$M."G`etMethod"($1,[type[]]$2).invoke(0,$3)}; $H=@(); $Z,(4*$Z+16)|% {$H += M "AllocHG`lobal" $I $_}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '22'; Value = ' M "WriteInt`Ptr" ($P,$P) ($H[0],$As.Handle); $A1.f1=131072; $A1.f2=$Z; $A1.f3=$H[0]; $A2.f1=1; $A2.f2=1; $A2.f3=1; $A2.f4=1'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '23'; Value = ' $A2.f6=$A1; $A3.f1=10*$Z+32; $A4.f1=$A3; $A4.f2=$H[1]; M "StructureTo`Ptr" ($D[2],$P,[boolean]) (($A2 -as $D[2]),$A4.f2,$false)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '24'; Value = ' $Run=@($null, "PowerShell -win 1 -nop -c iex `$env:R; # $id", 0, 0, 0, 0x0E080600, 0, $null, ($A4 -as $T[4]), ($A5 -as $T[5]))'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '25'; Value = ' F ''CreateProcess'' $Run; return}; $env:R=''''; rp $key $id -force; $priv=[diagnostics.process]."GetM`ember"(''SetPrivilege'',42)[0]'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '26'; Value = ' ''SeSecurityPrivilege'',''SeTakeOwnershipPrivilege'',''SeBackupPrivilege'',''SeRestorePrivilege'' |% {$priv.Invoke($null, @("$_",2))}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '27'; Value = ' $HKU=[uintptr][uint32]2147483651; $NT=''S-1-5-18''; $reg=($HKU,$NT,8,2,($HKU -as $D[9])); F ''RegOpenKeyEx'' $reg; $LNK=$reg[4]'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '28'; Value = ' function L ($1,$2,$3) {sp ''Registry::HKCR\AppID\{CDCBCFCA-3CDC-436f-A4E2-0E02075250C2}'' ''RunAs'' $3 -force -ea 0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '29'; Value = '  $b=[Text.Encoding]::Unicode.GetBytes("\Registry\User\$1"); F ''RegSetValueEx'' @($2,''SymbolicLinkValue'',0,6,[byte[]]$b,$b.Length)}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '30'; Value = ' function Q {[int](gwmi win32_process -filter ''name="explorer.exe"''|?{$_.getownersid().sid-eq$NT}|select -last 1).ProcessId}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '31'; Value = ' $env:wt=''PowerShell''; dir "$env:ProgramFiles\WindowsApps\Microsoft.WindowsTerminal*\wt.exe" -rec|% {$env:wt=''"''+$_.FullName+''" "-d ."''}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '32'; Value = ' $11bug=($((gwmi Win32_OperatingSystem).BuildNumber)-eq''22000'')-AND(($cmd-eq''file:'')-OR(test-path -lit $cmd -PathType Container))'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '33'; Value = ' if ($11bug) {''System.Windows.Forms'',''Microsoft.VisualBasic'' |% {$9=[Reflection.Assembly]::LoadWithPartialName("''$_")}}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '34'; Value = ' if ($11bug) {$path=''^(l)''+$($cmd -replace ''([\+\^\%\~\(\)\[\]])'',''{$1}'')+''{ENTER}''; $cmd=''control.exe''; $arg=''admintools''}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '35'; Value = ' L ($key-split''\\'')[1] $LNK ''''; $R=[diagnostics.process]::start($cmd,$arg); if ($R) {$R.PriorityClass=''High''; $R.WaitForExit()}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '36'; Value = ' if ($11bug) {$w=0; do {if($w-gt40){break}; sleep -mi 250;$w++} until (Q); [Microsoft.VisualBasic.Interaction]::AppActivate($(Q))}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '37'; Value = ' if ($11bug) {[Windows.Forms.SendKeys]::SendWait($path)}; do {sleep 7} while(Q); L ''.Default'' $LNK ''Interactive User'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '38'; Value = '''@; $V='''';''cmd'',''arg'',''id'',''key''|%{$V+="`n`$$_=''$($(gv $_ -val)-replace"''","''''")'';"}; sp $key $id $($V,$code) -type 7 -force -ea 0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '39'; Value = ' start PowerShell -args "-win 1 -nop -c `n$V `$env:R=(gi `$key -ea 0).getvalue(`$id)-join''''; iex `$env:R" -verb runas'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '40'; Value = '}; $A=,([environment]::commandline-split''-[-]%+ ?'',2)[1]-split''"([^"]+)"|([^ ]+)'',2|%{$_.Trim('' "'')}; RunAsTI $A[1] $A[2]; # AveYo, 2023.07.06'; Type = 'String' }
                @{ Path = 'HKLM:\SOFTWARE\AtlasOS\ExtractContextMenu'; Name = 'state'; Value = 1; Type = 'DWord' }
            )
            'WithWindowsTerminal' = @(
                @{ Path = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'; Name = '{9F156763-7844-4DC4-B2B1-901F640F5155}'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item1'; Name = 'MUIVerb'; Value = 'Windows Terminal'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item1'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item1\command'; Name = '(默认)'; Value = 'wt.exe -d "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'MUIVerb'; Value = 'Windows Terminal (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenElevatedCmd\command'; Name = '(默认)'; Value = 'mshta vbscript:createobject("shell.application").shellexecute("wt.exe","-d ""%V""","","runas",1)(close)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item1'; Name = 'MUIVerb'; Value = 'Windows Terminal'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item1'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item1\command'; Name = '(默认)'; Value = 'wt.exe -d "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'MUIVerb'; Value = 'Windows Terminal (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenElevatedCmd\command'; Name = '(默认)'; Value = 'mshta vbscript:createobject("shell.application").shellexecute("wt.exe","-d ""%V""","","runas",1)(close)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\LibraryFolder\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item1'; Name = 'MUIVerb'; Value = 'Windows Terminal'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item1'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item1\command'; Name = '(默认)'; Value = 'wt.exe -d "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'MUIVerb'; Value = 'Windows Terminal (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenElevatedCmd\command'; Name = '(默认)'; Value = 'mshta vbscript:createobject("shell.application").shellexecute("wt.exe","-d ""%V""","","runas",1)(close)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Drive\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'MUIVerb'; Value = 'Terminals'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'SubCommands'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2'; Name = '(默认)'; Value = 'Command Prompt'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\cmd2\command'; Name = '(默认)'; Value = 'cmd.exe /s /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals'; Name = '(默认)'; Value = 'PowerShell'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\AtlasTerminals\command'; Name = '(默认)'; Value = 'PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item1'; Name = 'MUIVerb'; Value = 'Windows Terminal'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item1'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item1\command'; Name = '(默认)'; Value = 'wt.exe -d "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item10'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'NoWorkingDirectory'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = '(默认)'; Value = 'Command Prompt (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'Icon'; Value = 'cmd.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'NeverDefault'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item2\command'; Name = '(默认)'; Value = 'PowerShell.exe -windowstyle hidden -Command "Start-Process cmd.exe -ArgumentList ''/s,/k,pushd,%V'' -Verb RunAs"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = '(默认)'; Value = 'PowerShell (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = 'Extended'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3'; Name = 'Icon'; Value = 'PowerShell.exe'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\Item3\command'; Name = '(默认)'; Value = 'PowerShell -WindowStyle Hidden -NoProfile -Command "Start-Process -Verb RunAs PowerShell.exe -ArgumentList \"-NoExit -Command Push-Location \\\"\"%V/\\\"\"\"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'MUIVerb'; Value = 'Windows Terminal (Admin)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenElevatedCmd'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenElevatedCmd\command'; Name = '(默认)'; Value = 'mshta vbscript:createobject("shell.application").shellexecute("wt.exe","-d ""%V""","","runas",1)(close)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPS'; Name = 'CommandFlags'; Value = 8; Type = 'DWord' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'MUIVerb'; Value = 'Command Prompt (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin'; Name = 'Icon'; Value = '%windir%\system32\cmd.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% cmd /k pushd "%V"'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'MUIVerb'; Value = 'PowerShell (System)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'Icon'; Value = '%windir%\System32\WindowsPowerShell\v1.0\PowerShell.exe,0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0'; Name = 'HasLUAShield'; Value = ''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\Directory\Background\shell\AtlasTerminals\shell\OpenPSAdmin0\command'; Name = '(默认)'; Value = 'PowerShell.exe -win 1 -nop -c iex((10..40|%%{(gp ''Registry::HKCR\TermsRunAsTI'' $_ -ea 0).$_})-join[char]10); # --%% PowerShell.exe -noexit -command Set-Location -literalPath ''%V'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '10'; Value = 'function RunAsTI ($cmd,$arg) { $id=''RunAsTI''; $key="Registry::HKU\$(((whoami /user)-split'' '')[-1])\Volatile Environment"; $code=@'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '11'; Value = ' $I=[int32]; $M=$I.module.gettype("System.Runtime.Interop`Services.Mar`shal"); $P=$I.module.gettype("System.Int`Ptr"); $S=[string]'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '12'; Value = ' $D=@(); $T=@(); $DM=[AppDomain]::CurrentDomain."DefineDynami`cAssembly"(1,1)."DefineDynami`cModule"(1); $Z=[uintptr]::size '; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '13'; Value = ' 0..5|% {$D += $DM."Defin`eType"("AveYo_$_",1179913,[ValueType])}; $D += [uintptr]; 4..6|% {$D += $D[$_]."MakeByR`efType"()}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '14'; Value = ' $F=''kernel'',''advapi'',''advapi'', ($S,$S,$I,$I,$I,$I,$I,$S,$D[7],$D[8]), ([uintptr],$S,$I,$I,$D[9]),([uintptr],$S,$I,$I,[byte[]],$I)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '15'; Value = ' 0..2|% {$9=$D[0]."DefinePInvok`eMethod"((''CreateProcess'',''RegOpenKeyEx'',''RegSetValueEx'')[$_],$F[$_]+''32'',8214,1,$S,$F[$_+3],1,4)}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '16'; Value = ' $DF=($P,$I,$P),($I,$I,$I,$I,$P,$D[1]),($I,$S,$S,$S,$I,$I,$I,$I,$I,$I,$I,$I,[int16],[int16],$P,$P,$P,$P),($D[3],$P),($P,$P,$I,$I)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '17'; Value = ' 1..5|% {$k=$_; $n=1; $DF[$_-1]|% {$9=$D[$k]."Defin`eField"(''f'' + $n++, $_, 6)}}; 0..5|% {$T += $D[$_]."Creat`eType"()}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '18'; Value = ' 0..5|% {nv "A$_" ([Activator]::CreateInstance($T[$_])) -fo}; function F ($1,$2) {$T[0]."G`etMethod"($1).invoke(0,$2)}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '19'; Value = ' $TI=(whoami /groups)-like''*1-16-16384*''; $As=0; if(!$cmd) {$cmd=''control'';$arg=''admintools''}; if ($cmd-eq''This PC''){$cmd=''file:''}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '20'; Value = ' if (!$TI) {''TrustedInstaller'',''lsass'',''winlogon''|% {if (!$As) {$9=sc.exe start $_; $As=@(get-process -name $_ -ea 0|% {$_})[0]}}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '21'; Value = ' function M ($1,$2,$3) {$M."G`etMethod"($1,[type[]]$2).invoke(0,$3)}; $H=@(); $Z,(4*$Z+16)|% {$H += M "AllocHG`lobal" $I $_}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '22'; Value = ' M "WriteInt`Ptr" ($P,$P) ($H[0],$As.Handle); $A1.f1=131072; $A1.f2=$Z; $A1.f3=$H[0]; $A2.f1=1; $A2.f2=1; $A2.f3=1; $A2.f4=1'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '23'; Value = ' $A2.f6=$A1; $A3.f1=10*$Z+32; $A4.f1=$A3; $A4.f2=$H[1]; M "StructureTo`Ptr" ($D[2],$P,[boolean]) (($A2 -as $D[2]),$A4.f2,$false)'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '24'; Value = ' $Run=@($null, "PowerShell -win 1 -nop -c iex `$env:R; # $id", 0, 0, 0, 0x0E080600, 0, $null, ($A4 -as $T[4]), ($A5 -as $T[5]))'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '25'; Value = ' F ''CreateProcess'' $Run; return}; $env:R=''''; rp $key $id -force; $priv=[diagnostics.process]."GetM`ember"(''SetPrivilege'',42)[0]'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '26'; Value = ' ''SeSecurityPrivilege'',''SeTakeOwnershipPrivilege'',''SeBackupPrivilege'',''SeRestorePrivilege'' |% {$priv.Invoke($null, @("$_",2))}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '27'; Value = ' $HKU=[uintptr][uint32]2147483651; $NT=''S-1-5-18''; $reg=($HKU,$NT,8,2,($HKU -as $D[9])); F ''RegOpenKeyEx'' $reg; $LNK=$reg[4]'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '28'; Value = ' function L ($1,$2,$3) {sp ''Registry::HKCR\AppID\{CDCBCFCA-3CDC-436f-A4E2-0E02075250C2}'' ''RunAs'' $3 -force -ea 0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '29'; Value = '  $b=[Text.Encoding]::Unicode.GetBytes("\Registry\User\$1"); F ''RegSetValueEx'' @($2,''SymbolicLinkValue'',0,6,[byte[]]$b,$b.Length)}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '30'; Value = ' function Q {[int](gwmi win32_process -filter ''name="explorer.exe"''|?{$_.getownersid().sid-eq$NT}|select -last 1).ProcessId}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '31'; Value = ' $env:wt=''PowerShell''; dir "$env:ProgramFiles\WindowsApps\Microsoft.WindowsTerminal*\wt.exe" -rec|% {$env:wt=''"''+$_.FullName+''" "-d ."''}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '32'; Value = ' $11bug=($((gwmi Win32_OperatingSystem).BuildNumber)-eq''22000'')-AND(($cmd-eq''file:'')-OR(test-path -lit $cmd -PathType Container))'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '33'; Value = ' if ($11bug) {''System.Windows.Forms'',''Microsoft.VisualBasic'' |% {$9=[Reflection.Assembly]::LoadWithPartialName("''$_")}}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '34'; Value = ' if ($11bug) {$path=''^(l)''+$($cmd -replace ''([\+\^\%\~\(\)\[\]])'',''{$1}'')+''{ENTER}''; $cmd=''control.exe''; $arg=''admintools''}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '35'; Value = ' L ($key-split''\\'')[1] $LNK ''''; $R=[diagnostics.process]::start($cmd,$arg); if ($R) {$R.PriorityClass=''High''; $R.WaitForExit()}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '36'; Value = ' if ($11bug) {$w=0; do {if($w-gt40){break}; sleep -mi 250;$w++} until (Q); [Microsoft.VisualBasic.Interaction]::AppActivate($(Q))}'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '37'; Value = ' if ($11bug) {[Windows.Forms.SendKeys]::SendWait($path)}; do {sleep 7} while(Q); L ''.Default'' $LNK ''Interactive User'''; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '38'; Value = '''@; $V='''';''cmd'',''arg'',''id'',''key''|%{$V+="`n`$$_=''$($(gv $_ -val)-replace"''","''''")'';"}; sp $key $id $($V,$code) -type 7 -force -ea 0'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '39'; Value = ' start PowerShell -args "-win 1 -nop -c `n$V `$env:R=(gi `$key -ea 0).getvalue(`$id)-join''''; iex `$env:R" -verb runas'; Type = 'String' }
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\TermsRunAsTI'; Name = '40'; Value = '}; $A=,([environment]::commandline-split''-[-]%+ ?'',2)[1]-split''"([^"]+)"|([^ ]+)'',2|%{$_.Trim('' "'')}; RunAsTI $A[1] $A[2]; # AveYo, 2023.07.06'; Type = 'String' }
                @{ Path = 'HKLM:\SOFTWARE\AtlasOS\ContextMenuTerminals'; Name = 'state'; Value = 0; Type = 'DWord' }
            )
        }
    }

    AddToFavoritesMenu = @{
        Group     = 'Interface'
        Label       = '右键“添加到收藏夹”'
        Description = '移除或恢复文件右键菜单中的“添加到收藏夹”。'
        Modes     = @('Removed', 'Added')
        Default   = 'Removed'
        AutoApply = $true
        Detect    = {
            $v = (Get-ItemProperty -LiteralPath 'Registry::HKEY_CLASSES_ROOT\*\shell\pintohomefile' -Name 'ProgrammaticAccessOnly' -ErrorAction SilentlyContinue).ProgrammaticAccessOnly
            if ($null -eq $v) { 'Added' } else { 'Removed' }
        }
        Registry  = @{
            'Removed' = @(
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\pintohomefile'; Name = 'ProgrammaticAccessOnly'; Value = ''; Type = 'String' }
            )
            'Added'   = @(
                @{ Path = 'Registry::HKEY_CLASSES_ROOT\*\shell\pintohomefile'; Name = 'ProgrammaticAccessOnly'; Remove = $true }
            )
        }
    }

}
