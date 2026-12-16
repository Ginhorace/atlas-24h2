@echo off
set "script=%windir%\AtlasModules\Scripts\New_Users.ps1"

if not exist "%script%" (
    echo Script not found: "%script%"
    exit /b 1
)

whoami /user | find /i "S-1-5-18" > nul 2>&1 || (
    call Run_As_TI.cmd "%~f0" %*
    exit /b
)

powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%script%"