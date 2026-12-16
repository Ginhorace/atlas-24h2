# Restore the old context menu: empty the InprocServer32 default value.
# OOBE-only complement to the !registryValue in qol.yml.
reg add "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" /t REG_SZ /d "" /f | Out-Null
