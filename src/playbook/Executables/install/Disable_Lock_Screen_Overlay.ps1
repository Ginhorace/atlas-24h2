# Disables the rotating lock screen feed for every logon UI creative key.
foreach ($userKey in (Get-ChildItem "HKLM:SOFTWARE\Microsoft\Windows\CurrentVersion\Authentication\LogonUI\Creative").PsPath) {
    New-ItemProperty -Path $userKey -Name 'RotatingLockScreenEnabled' -Value 0 -PropertyType DWord -Force | Out-Null
}
