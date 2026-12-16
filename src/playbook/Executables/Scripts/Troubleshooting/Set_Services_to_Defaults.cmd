@echo off
set "___args="%~f0" %*"
fltmc > nul 2>&1 || (
    powershell -c "Start-Process -Verb RunAs -FilePath 'cmd' -ArgumentList '/c %___args%'" 2> nul || (
        echo Administrator privileges are required.
        if "%*"=="" pause
        exit /b 1
    )
    exit /b
)

echo Resetting services to Atlas defaults...
powershell -NoP -EP Bypass -Command "Import-Module ($env:windir + '\AtlasModules\Scripts\Modules\Settings\Settings.psm1') -Force; Set-AtlasSetting -Name Bluetooth -Mode Enabled; Set-AtlasSetting -Name LanmanWorkstation -Mode Enabled; Set-AtlasSetting -Name NetworkDiscovery -Mode Enabled"

if not "%~1"=="/silent" (
    echo.
    echo Services reset to Atlas defaults.
    echo A restart is required to apply the changes.
    pause
)
exit /b
