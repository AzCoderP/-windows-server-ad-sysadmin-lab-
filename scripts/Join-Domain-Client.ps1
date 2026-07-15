#Requires -RunAsAdministrator
# Client (HR1 ve ya SMM1) ucun - Windows 10/11 PowerShell-da Administrator kimi

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('HR1', 'SMM1')]
    [string]$ComputerName,

    [string]$DomainName = 'b17son.local',
    [string]$DomainAdmin = 'Administrator',
    [string]$DomainPassword = 'P@ssw0rd123!'
)

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig
$domainDn = Get-DomainDistinguishedName -DomainName $DomainName

Write-Host "=== Client: $ComputerName -> $DomainName ===" -ForegroundColor Cyan

$cs = Get-CimInstance Win32_ComputerSystem
if ($cs.PartOfDomain) {
    Write-Host "[!] Kompüter artiq domain-dedir: $($cs.Domain)" -ForegroundColor Yellow
    exit 0
}

$ouPath = if ($ComputerName -eq 'HR1') {
    "OU=$($cfg.HrOuName),$domainDn"
}
else {
    "OU=$($cfg.SmmOuName),$domainDn"
}

$secure = ConvertTo-SecureString $DomainPassword -AsPlainText -Force
$cred = New-Object System.Management.Automation.PSCredential ($DomainAdmin, $secure)

if ($env:COMPUTERNAME -ne $ComputerName) {
    Rename-Computer -NewName $ComputerName -Force
    Write-Host "[OK] Ad deyisdirildi: $ComputerName. Restartdan sonra skripti yeniden isledin." -ForegroundColor Green
    Restart-Computer -Force
    exit 0
}

Add-Computer -DomainName $DomainName -Credential $cred -OUPath $ouPath -Force -Restart
# Qeyd: Windows 10/11 Pro lazimdir; Home edition domain join desteklemir