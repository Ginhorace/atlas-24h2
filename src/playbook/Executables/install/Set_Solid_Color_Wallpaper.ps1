# Applies the solid colour desktop background using SystemParametersInfo.
Add-Type -Namespace Win32 -Name Native -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Auto)] public static extern int SystemParametersInfo(int uAction, int uParam, string lpvParam, int fuWinIni);'
# SPI_SETDESKWALLPAPER (20) with an empty path repaints the desktop using the solid colour
[Win32.Native]::SystemParametersInfo(20, 0, '', 3) | Out-Null
