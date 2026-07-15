#Requires -RunAsAdministrator
# Addim 10: FSRM - JPG, PNG, MP4 bloklama

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

$hrPath  = Join-Path $cfg.ShareRoot 'HR'
$smmPath = Join-Path $cfg.ShareRoot 'SMM'
$groupName = 'Blocked_Media_Files'
$templateName = 'Block_JPG_PNG_MP4'

Write-Step "FSRM rolu qurasdirilir"

$fsrmFeature = Get-WindowsFeature FS-Resource-Manager
if ($fsrmFeature.InstallState -ne 'Installed') {
    Install-WindowsFeature -Name FS-Resource-Manager -IncludeManagementTools
}

Import-Module FileServerResourceManager -ErrorAction Stop

Write-Step "File Group yaradilir"

if (-not (Get-FsrmFileGroup -Name $groupName -ErrorAction SilentlyContinue)) {
    New-FsrmFileGroup -Name $groupName -IncludePattern @('*.jpg', '*.jpeg', '*.png', '*.mp4')
    Write-Ok "File group: $groupName"
}
else {
    Write-Ok "File group artiq movcuddur"
}

Write-Step "File Screen Template yaradilir"

if (-not (Get-FsrmFileScreenTemplate -Name $templateName -ErrorAction SilentlyContinue)) {
    New-FsrmFileScreenTemplate -Name $templateName -IncludeGroup $groupName -Active
    Write-Ok "Template: $templateName"
}
else {
    Write-Ok "Template artiq movcuddur"
}

Write-Step "File Screen tətbiq edilir"

foreach ($path in @($hrPath, $smmPath)) {
    $existing = Get-FsrmFileScreen -Path $path -ErrorAction SilentlyContinue
    if ($existing) {
        Remove-FsrmFileScreen -Path $path -Confirm:$false
    }
    New-FsrmFileScreen -Path $path -Template $templateName -Active
    Write-Ok "FSRM aktiv: $path"
}

Write-Step "Yoxlama"
Get-FsrmFileGroup | Format-Table Name, IncludedFileTemplates
Get-FsrmFileScreen | Format-Table Path, Template, Active