#Requires -RunAsAdministrator
# Layihenin butun tələblərinin yoxlanmasi

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

$results = @()

function Add-Result {
    param([string]$Requirement, [bool]$Passed, [string]$Details = '')
    $script:results += [pscustomobject]@{
        No           = $script:results.Count + 1
        Requirement  = $Requirement
        Status       = if ($Passed) { 'PASS' } else { 'FAIL' }
        Details      = $Details
    }
}

Write-Step "Layihe yoxlamasi baslayir"

# 1. Domain Controller
$isDc = Test-IsDomainController
Add-Result '1. Domain Controller' $isDc $(if ($isDc) { (Get-ADDomain).DNSRoot } else { 'DC deyil' })

if ($isDc) {
    Import-Module ActiveDirectory -ErrorAction SilentlyContinue

    # 2. Domain adi
    $domain = (Get-ADDomain).DNSRoot
    Add-Result '2. Domain: b17son.local' ($domain -eq $cfg.DomainName) $domain

    # 4. DHCP
    $dhcp = Get-DhcpServerv4Scope -ErrorAction SilentlyContinue
    Add-Result '4. DHCP Server' ([bool]$dhcp) $(if ($dhcp) { $dhcp.ScopeId -join ', ' } else { 'Yoxdur' })

    # 5. DNS youtube block
    $yt = Resolve-DnsName 'youtube.com' -Server $cfg.ServerIP -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -eq '0.0.0.0' }
    Add-Result '5. youtube.com -> 0.0.0.0' ([bool]$yt) $(if ($yt) { 'Bloklanib' } else { 'Islemir' })

    # 6. Share
    $share = Get-SmbShare -Name $cfg.ShareName -ErrorAction SilentlyContinue
    $hrExists = Test-Path (Join-Path $cfg.ShareRoot 'HR')
    $smmExists = Test-Path (Join-Path $cfg.ShareRoot 'SMM')
    Add-Result '6. Shared share + HR/SMM' ([bool]$share -and $hrExists -and $smmExists) $cfg.ShareName

    # 7. Groups
    $hrGroup = Get-ADGroup -Filter "SamAccountName -eq '$($cfg.HrGroupName)'" -ErrorAction SilentlyContinue
    $smmGroup = Get-ADGroup -Filter "SamAccountName -eq '$($cfg.SmmGroupName)'" -ErrorAction SilentlyContinue
    Add-Result '7. HR_users / SMM_users' ([bool]$hrGroup -and $smmGroup)

    # 8. OUs
    $hrOu = Get-ADOrganizationalUnit -Filter "Name -eq '$($cfg.HrOuName)'" -ErrorAction SilentlyContinue
    $smmOu = Get-ADOrganizationalUnit -Filter "Name -eq '$($cfg.SmmOuName)'" -ErrorAction SilentlyContinue
    Add-Result '8. HR / SMM OU' ([bool]$hrOu -and $smmOu)

    # 3. Clients in domain
    $hr1 = Get-ADComputer -Filter "Name -eq '$($cfg.HrClientName)'" -ErrorAction SilentlyContinue
    $smm1 = Get-ADComputer -Filter "Name -eq '$($cfg.SmmClientName)'" -ErrorAction SilentlyContinue
    $clientDetails = @()
    if ($hr1)  { $clientDetails += 'HR1 OK' }  else { $clientDetails += 'HR1 yox' }
    if ($smm1) { $clientDetails += 'SMM1 OK' } else { $clientDetails += 'SMM1 yox' }
    Add-Result '3. HR1 / SMM1 domain-de' ([bool]$hr1 -and $smm1) ($clientDetails -join ', ')

    # 10. FSRM
    $fsrm = Get-WindowsFeature FS-Resource-Manager
    $screens = $null
    if ($fsrm.InstallState -eq 'Installed') {
        Import-Module FileServerResourceManager -ErrorAction SilentlyContinue
        $screens = Get-FsrmFileScreen -ErrorAction SilentlyContinue
    }
    Add-Result '10. FSRM file screen' ($fsrm.InstallState -eq 'Installed' -and $screens.Count -ge 2) "Screens: $($screens.Count)"

    # 11. GPO
    $hrGpo = Get-GPO -Name $cfg.HrGpoName -ErrorAction SilentlyContinue
    $smmGpo = Get-GPO -Name $cfg.SmmGpoName -ErrorAction SilentlyContinue
    Add-Result '11. CMD GPO (HR/SMM)' ([bool]$hrGpo -and $smmGpo)
}

Write-Host ''
$results | Format-Table -AutoSize

$passed = ($results | Where-Object Status -eq 'PASS').Count
$total  = $results.Count
Write-Host "`nNetice: $passed / $total ugurlu" -ForegroundColor $(if ($passed -eq $total) { 'Green' } else { 'Yellow' })

if ($passed -lt $total) {
    Write-Warn "FAIL olan addimlari manual yoxlayin ve ya uygun skripti yeniden isledin."
}