# Saves the current AppX package list so Deprovision_AppX.ps1 can diff it later.
(Get-AppxPackage).PackageFamilyName |
    Out-File "$([Environment]::GetFolderPath('Windows'))\AtlasModules\AtlasPackagesOld.txt"
