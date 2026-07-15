#Requires -RunAsAdministrator
# Addim 1-2: Windows Server 2019 Core -> Domain Controller (b17son.local)
# Server Core-da PowerShell acib bu skripti isledin

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

Write-Step "Server IP konfiqurasiyasi"

$adapter = Get-NetAdapter | Where-Object Status -eq 'Up' | Select-Object -First 1
if (-not $adapter) {
    Write-Err "Aktiv network adapter tapilmadi"
    exit 1
}

$existing = Get-NetIPAddress -InterfaceIndex $adapter.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notlike '169.254*' }

if ($existing.IPAddress -ne $cfg.ServerIP) {
    if ($existing) {
        Remove-NetIPAddress -InterfaceIndex $adapter.ifIndex -Confirm:$false -ErrorAction SilentlyContinue
    }
    New-NetIPAddress -InterfaceIndex $adapter.ifIndex -IPAddress $cfg.ServerIP -PrefixLength 24 -DefaultGateway $cfg.Gateway
    Set-DnsClientServerAddress -InterfaceIndex $adapter.ifIndex -ServerAddresses $cfg.ServerIP
    Write-Ok "Server IP: $($cfg.ServerIP)"
}
else {
    Write-Ok "Server IP artiq duzgundur: $($cfg.ServerIP)"
}

if (Test-IsDomainController) {
    Write-Warn "Server artiq Domain Controller-dir. Addim kecildi."
    exit 0
}

Write-Step "Active Directory Domain Services qurasdirilir"

Install-WindowsFeature -Name AD-Domain-Services, DNS -IncludeManagementTools

$securePwd = ConvertTo-SecureString $cfg.SafeModePassword -AsPlainText -Force

Write-Step "Yeni forest yaradilir: $($cfg.DomainName)"

Install-ADDSForest `
    -DomainName $cfg.DomainName `
    -DomainNetbiosName $cfg.DomainNetBIOS `
    -SafeModeAdministratorPassword $securePwd `
    -InstallDns `
    -DomainMode WinThreshold `
    -ForestMode WinThreshold `
    -Force

Write-Ok "Domain Controller qurasdirildi. Server yeniden baslayacaq."
Write-Warn "Yeniden basladikdan sonra 02-Install-DHCP-DNS.ps1 skriptini isledin."