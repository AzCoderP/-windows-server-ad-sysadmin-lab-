#Requires -RunAsAdministrator
# Addim 4-5: DHCP Server + DNS youtube.com bloklama (0.0.0.0)

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

if (-not (Test-IsDomainController)) {
    Write-Err "Bu skript yalniz Domain Controller-da islemelidir"
    exit 1
}

$scopeId = ($cfg.DhcpStart -replace '\.\d+$', '.0')

Write-Step "DHCP Server rolu qurasdirilir"

$dhcpFeature = Get-WindowsFeature DHCP
if ($dhcpFeature.InstallState -ne 'Installed') {
    Install-WindowsFeature -Name DHCP -IncludeManagementTools
}

if (-not (Get-DhcpServerv4Scope -ScopeId $scopeId -ErrorAction SilentlyContinue)) {
    Add-DhcpServerv4Scope `
        -Name 'B17SON Client Scope' `
        -StartRange $cfg.DhcpStart `
        -EndRange $cfg.DhcpEnd `
        -SubnetMask $cfg.SubnetMask `
        -Description 'HR1 ve SMM1 client-lar ucun'

    Set-DhcpServerv4OptionValue `
        -ScopeId $scopeId `
        -DnsServer $cfg.ServerIP `
        -Router $cfg.Gateway `
        -DnsDomain $cfg.DomainName

    Write-Ok "DHCP scope yaradildi: $($cfg.DhcpStart) - $($cfg.DhcpEnd)"
}
else {
    Write-Ok "DHCP scope artiq movcuddur"
}

# DHCP authorization (DC uzerinde)
Add-DhcpServerInDC -DnsName "$env:COMPUTERNAME.$($cfg.DomainName)" -ErrorAction SilentlyContinue | Out-Null

Write-Step "DNS youtube.com zona (sinkhole) yaradilir"

if (-not (Get-DnsServerZone -Name 'youtube.com' -ErrorAction SilentlyContinue)) {
    Add-DnsServerPrimaryZone -Name 'youtube.com' -ZoneFile 'youtube.com.dns'
}

$youtubeRecords = @(
    @{ Name = '@';   Zone = 'youtube.com' }
    @{ Name = 'www'; Zone = 'youtube.com' }
)

foreach ($rec in $youtubeRecords) {
    $existing = Get-DnsServerResourceRecord -ZoneName $rec.Zone -Name $rec.Name -RRType A -ErrorAction SilentlyContinue
    if ($existing) {
        Remove-DnsServerResourceRecord -ZoneName $rec.Zone -Name $rec.Name -RRType A -Force
    }
    Add-DnsServerResourceRecordA -Name $rec.Name -ZoneName $rec.Zone -IPv4Address '0.0.0.0'
}

Write-Ok "youtube.com -> 0.0.0.0 bloklandi"

Write-Step "Yoxlama"
Resolve-DnsName youtube.com -Server $cfg.ServerIP -ErrorAction SilentlyContinue | Format-Table Name, IPAddress
Get-DhcpServerv4Scope | Format-Table ScopeId, Name, StartRange, EndRange