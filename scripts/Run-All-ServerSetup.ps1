#Requires -RunAsAdministrator
# Butun server konfiqurasiyasini ardicil isledir (DC artiq qurulubsa)

. "$PSScriptRoot\00-Config.ps1"

$scripts = @(
    '02-Install-DHCP-DNS.ps1'
    '03-Setup-AD-Structure.ps1'
    '04-Setup-FileShare-Permissions.ps1'
    '05-Setup-FSRM.ps1'
    '06-Setup-GroupPolicy.ps1'
    '08-Verify-Project.ps1'
)

foreach ($name in $scripts) {
    $path = Join-Path $PSScriptRoot $name
    Write-Host "`n>>>>>>>>>> $name <<<<<<<<<<" -ForegroundColor Magenta
    & $path
    if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) {
        Write-Err "$name ugursuz oldu. Dayandirildi."
        exit $LASTEXITCODE
    }
}

Write-Ok "Server konfiqurasiyasi tamamlandi."
Write-Warn "Indi client-lari (HR1, SMM1) domain-e qosun ve 07-Move-Clients-To-OU.ps1 isledin."