#Requires -RunAsAdministrator
<#
.SYNOPSIS
  B17SON Security Dashboard — READ-ONLY audit + color console + HTML report.

.DESCRIPTION
  Does NOT change domain, GPO, shares, DHCP, DNS, or any project files.
  Only reads status and writes a report file next to this script:
    Security-Dashboard-Report.html

  Usage (on Domain Controller, elevated PowerShell):
    cd C:\path\to\scripts
    .\09-Security-Dashboard.ps1

  Optional:
    .\09-Security-Dashboard.ps1 -OpenReport
    .\09-Security-Dashboard.ps1 -ReportPath "C:\Temp\dashboard.html"
#>

[CmdletBinding()]
param(
    [string]$ReportPath = '',
    [switch]$OpenReport
)

$ErrorActionPreference = 'Continue'

# --- Load project config (read only; does not modify 00-Config.ps1) ---
$configPath = Join-Path $PSScriptRoot '00-Config.ps1'
if (-not (Test-Path $configPath)) {
    Write-Host "[X] 00-Config.ps1 tapilmadi: $configPath" -ForegroundColor Red
    exit 2
}
. $configPath
$cfg = $script:ProjectConfig

if ([string]::IsNullOrWhiteSpace($ReportPath)) {
    $ReportPath = Join-Path $PSScriptRoot 'Security-Dashboard-Report.html'
}

$script:Checks = [System.Collections.Generic.List[object]]::new()
$script:StartedAt = Get-Date

function Add-Check {
    param(
        [string]$Category,
        [string]$Name,
        [ValidateSet('PASS', 'FAIL', 'WARN', 'SKIP')]
        [string]$Status,
        [string]$Detail = ''
    )
    $script:Checks.Add([pscustomobject]@{
        Category = $Category
        Name     = $Name
        Status   = $Status
        Detail   = $Detail
    })
}

function Write-CheckLine {
    param($Item)
    $color = switch ($Item.Status) {
        'PASS' { 'Green' }
        'FAIL' { 'Red' }
        'WARN' { 'Yellow' }
        'SKIP' { 'DarkGray' }
        default { 'White' }
    }
    $pad = 42
    $label = $Item.Name.PadRight($pad).Substring(0, [Math]::Min($pad, [Math]::Max($Item.Name.Length, $pad)))
    Write-Host ("  [{0}] {1} {2}" -f $Item.Status.PadRight(4), $label, $Item.Detail) -ForegroundColor $color
}

function Test-IdentityInAcl {
    param(
        [System.Security.AccessControl.FileSystemSecurity]$Acl,
        [string]$IdentityHint,
        [string]$AccessType = 'Allow'
    )
    foreach ($rule in $Acl.Access) {
        if ($rule.AccessControlType.ToString() -ne $AccessType) { continue }
        if ($rule.IdentityReference.Value -like "*$IdentityHint*") {
            return $true
        }
    }
    return $false
}

# ============================================================================
# BANNER
# ============================================================================
Write-Host ''
Write-Host '========================================================' -ForegroundColor Cyan
Write-Host '  B17SON SECURITY DASHBOARD  (READ-ONLY)' -ForegroundColor Cyan
Write-Host '  Domain lab audit — nothing is modified' -ForegroundColor DarkCyan
Write-Host ("  Time: {0}" -f $script:StartedAt.ToString('yyyy-MM-dd HH:mm:ss')) -ForegroundColor DarkCyan
Write-Host '========================================================' -ForegroundColor Cyan

# ============================================================================
# IDENTITY / DC
# ============================================================================
Write-Host ''
Write-Host '[IDENTITY]' -ForegroundColor Magenta

$isDc = $false
try {
    $isDc = Test-IsDomainController
}
catch {
    $isDc = $false
}

if ($isDc) {
    Add-Check 'IDENTITY' 'Host is Domain Controller' 'PASS' 'DomainRole >= 4'
}
else {
    Add-Check 'IDENTITY' 'Host is Domain Controller' 'FAIL' 'Bu skripti DC uzerinde isledin'
}

$hostName = $env:COMPUTERNAME
Add-Check 'IDENTITY' 'Computer name' 'PASS' $hostName

$serverIpOk = $false
$serverIpDetail = 'tapilmadi'
try {
    $addrs = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '127.*' }
    $match = $addrs | Where-Object { $_.IPAddress -eq $cfg.ServerIP }
    if ($match) {
        $serverIpOk = $true
        $serverIpDetail = $cfg.ServerIP
    }
    elseif ($addrs) {
        $serverIpDetail = ($addrs.IPAddress -join ', ')
    }
}
catch {
    $serverIpDetail = $_.Exception.Message
}
Add-Check 'IDENTITY' 'Server IP (expected)' $(if ($serverIpOk) { 'PASS' } else { 'WARN' }) $serverIpDetail

if ($isDc) {
    try {
        Import-Module ActiveDirectory -ErrorAction Stop
        $domain = Get-ADDomain
        $dnsRoot = $domain.DNSRoot
        if ($dnsRoot -eq $cfg.DomainName) {
            Add-Check 'IDENTITY' 'Domain name' 'PASS' $dnsRoot
        }
        else {
            Add-Check 'IDENTITY' 'Domain name' 'FAIL' "Got $dnsRoot / expected $($cfg.DomainName)"
        }
        Add-Check 'IDENTITY' 'Domain DN' 'PASS' $domain.DistinguishedName
    }
    catch {
        Add-Check 'IDENTITY' 'Domain name' 'FAIL' $_.Exception.Message
    }

    try {
        $adFeature = Get-WindowsFeature AD-Domain-Services -ErrorAction SilentlyContinue
        if ($adFeature -and $adFeature.InstallState -eq 'Installed') {
            Add-Check 'IDENTITY' 'AD DS role' 'PASS' 'Installed'
        }
        else {
            Add-Check 'IDENTITY' 'AD DS role' 'FAIL' 'Not installed'
        }
    }
    catch {
        Add-Check 'IDENTITY' 'AD DS role' 'SKIP' $_.Exception.Message
    }

    # OU
    try {
        $hrOu = Get-ADOrganizationalUnit -Filter "Name -eq '$($cfg.HrOuName)'" -ErrorAction SilentlyContinue
        $smmOu = Get-ADOrganizationalUnit -Filter "Name -eq '$($cfg.SmmOuName)'" -ErrorAction SilentlyContinue
        if ($hrOu -and $smmOu) {
            Add-Check 'IDENTITY' 'OUs HR / SMM' 'PASS' 'Both exist'
        }
        elseif ($hrOu -or $smmOu) {
            Add-Check 'IDENTITY' 'OUs HR / SMM' 'FAIL' 'Only one OU found'
        }
        else {
            Add-Check 'IDENTITY' 'OUs HR / SMM' 'FAIL' 'Missing'
        }
    }
    catch {
        Add-Check 'IDENTITY' 'OUs HR / SMM' 'FAIL' $_.Exception.Message
    }

    # Groups
    try {
        $hrGroup = Get-ADGroup -Identity $cfg.HrGroupName -ErrorAction SilentlyContinue
        $smmGroup = Get-ADGroup -Identity $cfg.SmmGroupName -ErrorAction SilentlyContinue
        if ($hrGroup -and $smmGroup) {
            Add-Check 'IDENTITY' 'Security groups' 'PASS' "$($cfg.HrGroupName), $($cfg.SmmGroupName)"
        }
        else {
            Add-Check 'IDENTITY' 'Security groups' 'FAIL' 'HR_users and/or SMM_users missing'
        }
    }
    catch {
        Add-Check 'IDENTITY' 'Security groups' 'FAIL' $_.Exception.Message
    }

    # Users + membership
    try {
        $hrUser = Get-ADUser -Identity $cfg.HrUserName -Properties Enabled -ErrorAction SilentlyContinue
        $smmUser = Get-ADUser -Identity $cfg.SmmUserName -Properties Enabled -ErrorAction SilentlyContinue
        if ($hrUser -and $smmUser -and $hrUser.Enabled -and $smmUser.Enabled) {
            Add-Check 'IDENTITY' 'Users HR / SMM enabled' 'PASS' 'Both enabled'
        }
        elseif ($hrUser -and $smmUser) {
            Add-Check 'IDENTITY' 'Users HR / SMM enabled' 'WARN' 'User exists but disabled'
        }
        else {
            Add-Check 'IDENTITY' 'Users HR / SMM enabled' 'FAIL' 'User missing'
        }

        $hrMembers = @()
        $smmMembers = @()
        if ($hrGroup) { $hrMembers = @(Get-ADGroupMember -Identity $cfg.HrGroupName -ErrorAction SilentlyContinue | Select-Object -ExpandProperty SamAccountName) }
        if ($smmGroup) { $smmMembers = @(Get-ADGroupMember -Identity $cfg.SmmGroupName -ErrorAction SilentlyContinue | Select-Object -ExpandProperty SamAccountName) }

        $hrIn = $hrMembers -contains $cfg.HrUserName
        $smmIn = $smmMembers -contains $cfg.SmmUserName
        if ($hrIn -and $smmIn) {
            Add-Check 'IDENTITY' 'Group membership' 'PASS' 'HR in HR_users, SMM in SMM_users'
        }
        else {
            Add-Check 'IDENTITY' 'Group membership' 'FAIL' "HR in group=$hrIn; SMM in group=$smmIn"
        }
    }
    catch {
        Add-Check 'IDENTITY' 'Users / membership' 'FAIL' $_.Exception.Message
    }

    # Computers
    try {
        $hr1 = Get-ADComputer -Identity $cfg.HrClientName -ErrorAction SilentlyContinue
        $smm1 = Get-ADComputer -Identity $cfg.SmmClientName -ErrorAction SilentlyContinue
        if ($hr1 -and $smm1) {
            Add-Check 'IDENTITY' 'Clients in AD (HR1/SMM1)' 'PASS' 'Both computer accounts exist'
        }
        elseif ($hr1 -or $smm1) {
            Add-Check 'IDENTITY' 'Clients in AD (HR1/SMM1)' 'WARN' 'Only one client joined'
        }
        else {
            Add-Check 'IDENTITY' 'Clients in AD (HR1/SMM1)' 'WARN' 'No clients joined yet (optional until join)'
        }

        if ($hr1) {
            if ($hr1.DistinguishedName -match "OU=$($cfg.HrOuName),") {
                Add-Check 'IDENTITY' 'HR1 in OU=HR' 'PASS' $hr1.DistinguishedName
            }
            else {
                Add-Check 'IDENTITY' 'HR1 in OU=HR' 'WARN' "Still: $($hr1.DistinguishedName)"
            }
        }
        if ($smm1) {
            if ($smm1.DistinguishedName -match "OU=$($cfg.SmmOuName),") {
                Add-Check 'IDENTITY' 'SMM1 in OU=SMM' 'PASS' $smm1.DistinguishedName
            }
            else {
                Add-Check 'IDENTITY' 'SMM1 in OU=SMM' 'WARN' "Still: $($smm1.DistinguishedName)"
            }
        }
    }
    catch {
        Add-Check 'IDENTITY' 'Client computers' 'SKIP' $_.Exception.Message
    }
}
else {
    Add-Check 'IDENTITY' 'AD deep checks' 'SKIP' 'Not a DC — AD checks skipped'
}

# Print identity lines so far
$script:Checks | Where-Object Category -eq 'IDENTITY' | ForEach-Object { Write-CheckLine $_ }

# ============================================================================
# NETWORK
# ============================================================================
Write-Host ''
Write-Host '[NETWORK]' -ForegroundColor Magenta

try {
    $dhcpFeature = Get-WindowsFeature DHCP -ErrorAction SilentlyContinue
    if ($dhcpFeature -and $dhcpFeature.InstallState -eq 'Installed') {
        Add-Check 'NETWORK' 'DHCP role' 'PASS' 'Installed'
    }
    else {
        Add-Check 'NETWORK' 'DHCP role' 'FAIL' 'Not installed'
    }
}
catch {
    Add-Check 'NETWORK' 'DHCP role' 'SKIP' $_.Exception.Message
}

try {
    $scope = Get-DhcpServerv4Scope -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($scope) {
        $startOk = $scope.StartRange.IPAddressToString -eq $cfg.DhcpStart -or $scope.StartRange -eq $cfg.DhcpStart
        $endOk = $scope.EndRange.IPAddressToString -eq $cfg.DhcpEnd -or $scope.EndRange -eq $cfg.DhcpEnd
        # StartRange/EndRange may be IPAddress objects
        $startStr = if ($scope.StartRange.IPAddressToString) { $scope.StartRange.IPAddressToString } else { [string]$scope.StartRange }
        $endStr = if ($scope.EndRange.IPAddressToString) { $scope.EndRange.IPAddressToString } else { [string]$scope.EndRange }
        $rangeOk = ($startStr -eq $cfg.DhcpStart) -and ($endStr -eq $cfg.DhcpEnd)
        Add-Check 'NETWORK' 'DHCP scope range' $(if ($rangeOk) { 'PASS' } else { 'WARN' }) "$startStr - $endStr"
    }
    else {
        Add-Check 'NETWORK' 'DHCP scope range' 'FAIL' 'No scope'
    }
}
catch {
    Add-Check 'NETWORK' 'DHCP scope range' 'FAIL' $_.Exception.Message
}

try {
    $opt = Get-DhcpServerv4OptionValue -ErrorAction SilentlyContinue
    $dnsOpt = $opt | Where-Object { $_.OptionId -eq 6 }
    $routerOpt = $opt | Where-Object { $_.OptionId -eq 3 }
    $dnsVal = if ($dnsOpt) { ($dnsOpt.Value -join ',') } else { '' }
    $routerVal = if ($routerOpt) { ($routerOpt.Value -join ',') } else { '' }
    $dnsOk = $dnsVal -like "*$($cfg.ServerIP)*"
    $routerOk = $routerVal -like "*$($cfg.Gateway)*"
    if ($dnsOk -and $routerOk) {
        Add-Check 'NETWORK' 'DHCP options (DNS/Router)' 'PASS' "DNS=$dnsVal Router=$routerVal"
    }
    elseif ($dnsOpt -or $routerOpt) {
        Add-Check 'NETWORK' 'DHCP options (DNS/Router)' 'WARN' "DNS=$dnsVal Router=$routerVal"
    }
    else {
        # try scope-level
        $scopeId = $null
        try {
            $scopeId = (Get-DhcpServerv4Scope -ErrorAction SilentlyContinue | Select-Object -First 1).ScopeId
            if ($scopeId) {
                $opt = Get-DhcpServerv4OptionValue -ScopeId $scopeId -ErrorAction SilentlyContinue
                $dnsOpt = $opt | Where-Object { $_.OptionId -eq 6 }
                $routerOpt = $opt | Where-Object { $_.OptionId -eq 3 }
                $dnsVal = if ($dnsOpt) { ($dnsOpt.Value -join ',') } else { '' }
                $routerVal = if ($routerOpt) { ($routerOpt.Value -join ',') } else { '' }
                $dnsOk = $dnsVal -like "*$($cfg.ServerIP)*"
                $routerOk = $routerVal -like "*$($cfg.Gateway)*"
            }
        }
        catch { }

        if ($dnsOk -and $routerOk) {
            Add-Check 'NETWORK' 'DHCP options (DNS/Router)' 'PASS' "DNS=$dnsVal Router=$routerVal"
        }
        else {
            Add-Check 'NETWORK' 'DHCP options (DNS/Router)' 'WARN' "Could not fully verify options"
        }
    }
}
catch {
    Add-Check 'NETWORK' 'DHCP options (DNS/Router)' 'SKIP' $_.Exception.Message
}

try {
    $dnsFeature = Get-WindowsFeature DNS -ErrorAction SilentlyContinue
    if ($dnsFeature -and $dnsFeature.InstallState -eq 'Installed') {
        Add-Check 'NETWORK' 'DNS role' 'PASS' 'Installed'
    }
    else {
        Add-Check 'NETWORK' 'DNS role' 'FAIL' 'Not installed'
    }
}
catch {
    Add-Check 'NETWORK' 'DNS role' 'SKIP' $_.Exception.Message
}

try {
    $ytZone = Get-DnsServerZone -Name 'youtube.com' -ErrorAction SilentlyContinue
    if ($ytZone) {
        Add-Check 'NETWORK' 'DNS zone youtube.com' 'PASS' 'Zone exists'
    }
    else {
        Add-Check 'NETWORK' 'DNS zone youtube.com' 'FAIL' 'Zone missing'
    }
}
catch {
    Add-Check 'NETWORK' 'DNS zone youtube.com' 'FAIL' $_.Exception.Message
}

try {
    $yt = Resolve-DnsName -Name 'youtube.com' -Server $cfg.ServerIP -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -eq '0.0.0.0' }
    if ($yt) {
        Add-Check 'NETWORK' 'youtube.com sinkhole' 'PASS' '0.0.0.0'
    }
    else {
        $any = Resolve-DnsName -Name 'youtube.com' -Server $cfg.ServerIP -ErrorAction SilentlyContinue |
            Select-Object -First 1 -ExpandProperty IPAddress -ErrorAction SilentlyContinue
        Add-Check 'NETWORK' 'youtube.com sinkhole' 'FAIL' $(if ($any) { "Got $any" } else { 'No answer' })
    }
}
catch {
    Add-Check 'NETWORK' 'youtube.com sinkhole' 'FAIL' $_.Exception.Message
}

try {
    $www = Resolve-DnsName -Name 'www.youtube.com' -Server $cfg.ServerIP -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -eq '0.0.0.0' }
    if ($www) {
        Add-Check 'NETWORK' 'www.youtube.com sinkhole' 'PASS' '0.0.0.0'
    }
    else {
        Add-Check 'NETWORK' 'www.youtube.com sinkhole' 'WARN' 'Not 0.0.0.0 or not set'
    }
}
catch {
    Add-Check 'NETWORK' 'www.youtube.com sinkhole' 'WARN' $_.Exception.Message
}

try {
    $leases = @(Get-DhcpServerv4Lease -ErrorAction SilentlyContinue)
    if ($leases.Count -gt 0) {
        $names = ($leases | Select-Object -First 5 | ForEach-Object {
            if ($_.HostName) { $_.HostName } else { $_.IPAddress }
        }) -join ', '
        Add-Check 'NETWORK' 'DHCP active leases' 'PASS' "$($leases.Count) lease(s): $names"
    }
    else {
        Add-Check 'NETWORK' 'DHCP active leases' 'WARN' 'No leases yet (clients may be off)'
    }
}
catch {
    Add-Check 'NETWORK' 'DHCP active leases' 'SKIP' $_.Exception.Message
}

$script:Checks | Where-Object Category -eq 'NETWORK' | ForEach-Object { Write-CheckLine $_ }

# ============================================================================
# DATA (share / NTFS / FSRM)
# ============================================================================
Write-Host ''
Write-Host '[DATA]' -ForegroundColor Magenta

$hrPath = Join-Path $cfg.ShareRoot 'HR'
$smmPath = Join-Path $cfg.ShareRoot 'SMM'

$share = Get-SmbShare -Name $cfg.ShareName -ErrorAction SilentlyContinue
$hrExists = Test-Path -LiteralPath $hrPath
$smmExists = Test-Path -LiteralPath $smmPath

if ($share -and $hrExists -and $smmExists) {
    Add-Check 'DATA' 'SMB share + HR/SMM folders' 'PASS' "\\$($env:COMPUTERNAME)\$($cfg.ShareName)"
}
elseif ($hrExists -or $smmExists -or $share) {
    Add-Check 'DATA' 'SMB share + HR/SMM folders' 'FAIL' "Share=$([bool]$share) HR=$hrExists SMM=$smmExists"
}
else {
    Add-Check 'DATA' 'SMB share + HR/SMM folders' 'FAIL' 'Missing share/folders'
}

# NTFS isolation (read-only ACL inspect)
if ($hrExists) {
    try {
        $acl = Get-Acl -LiteralPath $hrPath
        $hrOk = Test-IdentityInAcl -Acl $acl -IdentityHint $cfg.HrGroupName
        $smmOnHr = Test-IdentityInAcl -Acl $acl -IdentityHint $cfg.SmmGroupName
        if ($hrOk -and -not $smmOnHr) {
            Add-Check 'DATA' 'NTFS HR isolation' 'PASS' 'HR_users present; SMM_users not on HR'
        }
        elseif ($hrOk -and $smmOnHr) {
            Add-Check 'DATA' 'NTFS HR isolation' 'FAIL' 'SMM_users unexpectedly on HR folder'
        }
        elseif (-not $hrOk) {
            Add-Check 'DATA' 'NTFS HR isolation' 'FAIL' 'HR_users not found on ACL'
        }
        else {
            Add-Check 'DATA' 'NTFS HR isolation' 'WARN' 'Could not fully interpret ACL'
        }
    }
    catch {
        Add-Check 'DATA' 'NTFS HR isolation' 'SKIP' $_.Exception.Message
    }
}
else {
    Add-Check 'DATA' 'NTFS HR isolation' 'SKIP' 'HR path missing'
}

if ($smmExists) {
    try {
        $acl = Get-Acl -LiteralPath $smmPath
        $smmOk = Test-IdentityInAcl -Acl $acl -IdentityHint $cfg.SmmGroupName
        $hrOnSmm = Test-IdentityInAcl -Acl $acl -IdentityHint $cfg.HrGroupName
        if ($smmOk -and -not $hrOnSmm) {
            Add-Check 'DATA' 'NTFS SMM isolation' 'PASS' 'SMM_users present; HR_users not on SMM'
        }
        elseif ($smmOk -and $hrOnSmm) {
            Add-Check 'DATA' 'NTFS SMM isolation' 'FAIL' 'HR_users unexpectedly on SMM folder'
        }
        elseif (-not $smmOk) {
            Add-Check 'DATA' 'NTFS SMM isolation' 'FAIL' 'SMM_users not found on ACL'
        }
        else {
            Add-Check 'DATA' 'NTFS SMM isolation' 'WARN' 'Could not fully interpret ACL'
        }
    }
    catch {
        Add-Check 'DATA' 'NTFS SMM isolation' 'SKIP' $_.Exception.Message
    }
}
else {
    Add-Check 'DATA' 'NTFS SMM isolation' 'SKIP' 'SMM path missing'
}

try {
    $fsrmFeature = Get-WindowsFeature FS-Resource-Manager -ErrorAction SilentlyContinue
    if ($fsrmFeature -and $fsrmFeature.InstallState -eq 'Installed') {
        Add-Check 'DATA' 'FSRM role' 'PASS' 'Installed'
        Import-Module FileServerResourceManager -ErrorAction SilentlyContinue
        $screens = @(Get-FsrmFileScreen -ErrorAction SilentlyContinue)
        if ($screens.Count -ge 2) {
            Add-Check 'DATA' 'FSRM file screens' 'PASS' "$($screens.Count) screen(s)"
        }
        elseif ($screens.Count -eq 1) {
            Add-Check 'DATA' 'FSRM file screens' 'WARN' 'Only 1 screen (expected HR+SMM)'
        }
        else {
            Add-Check 'DATA' 'FSRM file screens' 'FAIL' 'No file screens'
        }

        $fg = Get-FsrmFileGroup -Name 'Blocked_Media_Files' -ErrorAction SilentlyContinue
        if ($fg) {
            Add-Check 'DATA' 'FSRM media file group' 'PASS' 'Blocked_Media_Files'
        }
        else {
            Add-Check 'DATA' 'FSRM media file group' 'WARN' 'Blocked_Media_Files not found by name'
        }
    }
    else {
        Add-Check 'DATA' 'FSRM role' 'FAIL' 'Not installed'
        Add-Check 'DATA' 'FSRM file screens' 'FAIL' 'Role missing'
    }
}
catch {
    Add-Check 'DATA' 'FSRM checks' 'SKIP' $_.Exception.Message
}

$script:Checks | Where-Object Category -eq 'DATA' | ForEach-Object { Write-CheckLine $_ }

# ============================================================================
# POLICY (GPO)
# ============================================================================
Write-Host ''
Write-Host '[POLICY]' -ForegroundColor Magenta

if ($isDc) {
    try {
        Import-Module GroupPolicy -ErrorAction SilentlyContinue
        $hrGpo = Get-GPO -Name $cfg.HrGpoName -ErrorAction SilentlyContinue
        $smmGpo = Get-GPO -Name $cfg.SmmGpoName -ErrorAction SilentlyContinue

        if ($hrGpo) {
            Add-Check 'POLICY' 'GPO HR (block CMD)' 'PASS' $cfg.HrGpoName
        }
        else {
            Add-Check 'POLICY' 'GPO HR (block CMD)' 'FAIL' 'Missing'
        }
        if ($smmGpo) {
            Add-Check 'POLICY' 'GPO SMM (allow CMD)' 'PASS' $cfg.SmmGpoName
        }
        else {
            Add-Check 'POLICY' 'GPO SMM (allow CMD)' 'FAIL' 'Missing'
        }

        $domainDn = (Get-ADDomain).DistinguishedName
        $hrOuDn = "OU=$($cfg.HrOuName),$domainDn"
        $smmOuDn = "OU=$($cfg.SmmOuName),$domainDn"

        try {
            $hrLinks = @(Get-GPInheritance -Target $hrOuDn -ErrorAction SilentlyContinue | Select-Object -ExpandProperty GpoLinks)
            $hrLinked = $hrLinks | Where-Object { $_.DisplayName -eq $cfg.HrGpoName -or $_.GpoId -eq $hrGpo.Id }
            if ($hrGpo -and $hrLinked) {
                Add-Check 'POLICY' 'HR GPO linked to OU=HR' 'PASS' $hrOuDn
            }
            elseif ($hrGpo) {
                Add-Check 'POLICY' 'HR GPO linked to OU=HR' 'FAIL' 'GPO exists but not linked'
            }
            else {
                Add-Check 'POLICY' 'HR GPO linked to OU=HR' 'FAIL' 'GPO missing'
            }
        }
        catch {
            Add-Check 'POLICY' 'HR GPO linked to OU=HR' 'WARN' $_.Exception.Message
        }

        try {
            $smmLinks = @(Get-GPInheritance -Target $smmOuDn -ErrorAction SilentlyContinue | Select-Object -ExpandProperty GpoLinks)
            $smmLinked = $smmLinks | Where-Object { $_.DisplayName -eq $cfg.SmmGpoName -or $_.GpoId -eq $smmGpo.Id }
            if ($smmGpo -and $smmLinked) {
                Add-Check 'POLICY' 'SMM GPO linked to OU=SMM' 'PASS' $smmOuDn
            }
            elseif ($smmGpo) {
                Add-Check 'POLICY' 'SMM GPO linked to OU=SMM' 'FAIL' 'GPO exists but not linked'
            }
            else {
                Add-Check 'POLICY' 'SMM GPO linked to OU=SMM' 'FAIL' 'GPO missing'
            }
        }
        catch {
            Add-Check 'POLICY' 'SMM GPO linked to OU=SMM' 'WARN' $_.Exception.Message
        }

        # Optional: read DisableCMD registry value from GPO
        if ($hrGpo) {
            try {
                $val = Get-GPRegistryValue -Guid $hrGpo.Id -Key 'HKCU\Software\Policies\Microsoft\Windows\System' -ValueName 'DisableCMD' -ErrorAction SilentlyContinue
                if ($val -and [int]$val.Value -eq 2) {
                    Add-Check 'POLICY' 'HR DisableCMD=2 (block)' 'PASS' "Value=$($val.Value)"
                }
                elseif ($val) {
                    Add-Check 'POLICY' 'HR DisableCMD=2 (block)' 'WARN' "Value=$($val.Value) (expected 2)"
                }
                else {
                    Add-Check 'POLICY' 'HR DisableCMD=2 (block)' 'WARN' 'Registry value not readable'
                }
            }
            catch {
                Add-Check 'POLICY' 'HR DisableCMD=2 (block)' 'WARN' 'Could not read GPO registry value'
            }
        }
    }
    catch {
        Add-Check 'POLICY' 'GPO checks' 'FAIL' $_.Exception.Message
    }
}
else {
    Add-Check 'POLICY' 'GPO checks' 'SKIP' 'Not a DC'
}

$script:Checks | Where-Object Category -eq 'POLICY' | ForEach-Object { Write-CheckLine $_ }

# ============================================================================
# SUMMARY
# ============================================================================
$pass = @($script:Checks | Where-Object Status -eq 'PASS').Count
$fail = @($script:Checks | Where-Object Status -eq 'FAIL').Count
$warn = @($script:Checks | Where-Object Status -eq 'WARN').Count
$skip = @($script:Checks | Where-Object Status -eq 'SKIP').Count
$total = $script:Checks.Count
$scored = $pass + $fail + $warn
$scorePct = if ($scored -gt 0) { [math]::Round(100.0 * $pass / $scored, 1) } else { 0 }

$overall = if ($fail -gt 0) { 'NEEDS ATTENTION' } elseif ($warn -gt 0) { 'OK WITH WARNINGS' } else { 'HEALTHY' }
$overallColor = if ($fail -gt 0) { 'Red' } elseif ($warn -gt 0) { 'Yellow' } else { 'Green' }

Write-Host ''
Write-Host '--------------------------------------------------------' -ForegroundColor DarkGray
Write-Host ("  SUMMARY:  {0} PASS  |  {1} FAIL  |  {2} WARN  |  {3} SKIP" -f $pass, $fail, $warn, $skip) -ForegroundColor White
Write-Host ("  SCORE:    {0}%  ({1}/{2} scored checks passed)" -f $scorePct, $pass, $scored) -ForegroundColor White
Write-Host ("  OVERALL:  {0}" -f $overall) -ForegroundColor $overallColor
Write-Host '--------------------------------------------------------' -ForegroundColor DarkGray
Write-Host '  Mode: READ-ONLY (no domain/project changes)' -ForegroundColor DarkGray

# ============================================================================
# HTML REPORT
# ============================================================================
function ConvertTo-HtmlEncoded {
    param([string]$Text)
    if ($null -eq $Text) { return '' }
    ($Text -replace '&', '&amp;' -replace '<', '&lt;' -replace '>', '&gt;' -replace '"', '&quot;')
}

$rows = foreach ($c in $script:Checks) {
    $badgeClass = $c.Status.ToLower()
    @"
<tr>
  <td>$(ConvertTo-HtmlEncoded $c.Category)</td>
  <td>$(ConvertTo-HtmlEncoded $c.Name)</td>
  <td><span class="badge $badgeClass">$(ConvertTo-HtmlEncoded $c.Status)</span></td>
  <td>$(ConvertTo-HtmlEncoded $c.Detail)</td>
</tr>
"@
}

$endedAt = Get-Date
$durationSec = [math]::Round(($endedAt - $script:StartedAt).TotalSeconds, 1)
$overallClass = if ($fail -gt 0) { 'bad' } elseif ($warn -gt 0) { 'warn' } else { 'good' }

$html = @"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>B17SON Security Dashboard</title>
  <style>
    :root {
      --bg: #0f1419;
      --card: #1a2332;
      --text: #e7ecf3;
      --muted: #8b9bb4;
      --line: #2a3548;
      --pass: #22c55e;
      --fail: #ef4444;
      --warn: #eab308;
      --skip: #6b7280;
      --accent: #38bdf8;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: Segoe UI, system-ui, sans-serif;
      background: radial-gradient(1200px 600px at 10% -10%, #1e3a5f 0%, transparent 50%), var(--bg);
      color: var(--text);
      padding: 32px 20px 48px;
    }
    .wrap { max-width: 1000px; margin: 0 auto; }
    h1 { margin: 0 0 6px; font-size: 1.6rem; letter-spacing: 0.02em; }
    .sub { color: var(--muted); margin-bottom: 24px; font-size: 0.95rem; }
    .cards {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(140px, 1fr));
      gap: 12px;
      margin-bottom: 20px;
    }
    .card {
      background: var(--card);
      border: 1px solid var(--line);
      border-radius: 12px;
      padding: 14px 16px;
    }
    .card .label { color: var(--muted); font-size: 0.75rem; text-transform: uppercase; letter-spacing: 0.06em; }
    .card .value { font-size: 1.5rem; font-weight: 700; margin-top: 4px; }
    .card.pass .value { color: var(--pass); }
    .card.fail .value { color: var(--fail); }
    .card.warn .value { color: var(--warn); }
    .card.skip .value { color: var(--skip); }
    .card.score .value { color: var(--accent); }
    .overall {
      border-radius: 12px;
      padding: 14px 18px;
      margin-bottom: 20px;
      border: 1px solid var(--line);
      background: var(--card);
      font-weight: 600;
    }
    .overall.good { border-color: #166534; color: var(--pass); }
    .overall.warn { border-color: #854d0e; color: var(--warn); }
    .overall.bad { border-color: #991b1b; color: var(--fail); }
    table {
      width: 100%;
      border-collapse: collapse;
      background: var(--card);
      border-radius: 12px;
      overflow: hidden;
      border: 1px solid var(--line);
    }
    th, td {
      text-align: left;
      padding: 10px 12px;
      border-bottom: 1px solid var(--line);
      vertical-align: top;
      font-size: 0.92rem;
    }
    th {
      background: #121a27;
      color: var(--muted);
      font-size: 0.75rem;
      text-transform: uppercase;
      letter-spacing: 0.05em;
    }
    tr:last-child td { border-bottom: none; }
    .badge {
      display: inline-block;
      min-width: 52px;
      text-align: center;
      padding: 3px 8px;
      border-radius: 999px;
      font-size: 0.75rem;
      font-weight: 700;
      letter-spacing: 0.04em;
    }
    .badge.pass { background: rgba(34,197,94,0.15); color: var(--pass); }
    .badge.fail { background: rgba(239,68,68,0.15); color: var(--fail); }
    .badge.warn { background: rgba(234,179,8,0.15); color: var(--warn); }
    .badge.skip { background: rgba(107,114,128,0.2); color: #cbd5e1; }
    footer {
      margin-top: 18px;
      color: var(--muted);
      font-size: 0.8rem;
      line-height: 1.5;
    }
    code { color: #93c5fd; }
  </style>
</head>
<body>
  <div class="wrap">
    <h1>B17SON Security Dashboard</h1>
    <div class="sub">
      Read-only lab audit &middot; Domain: <strong>$(ConvertTo-HtmlEncoded $cfg.DomainName)</strong>
      &middot; Host: <strong>$(ConvertTo-HtmlEncoded $hostName)</strong>
      &middot; Generated: $(ConvertTo-HtmlEncoded $endedAt.ToString('yyyy-MM-dd HH:mm:ss'))
      &middot; Duration: ${durationSec}s
    </div>

    <div class="cards">
      <div class="card pass"><div class="label">PASS</div><div class="value">$pass</div></div>
      <div class="card fail"><div class="label">FAIL</div><div class="value">$fail</div></div>
      <div class="card warn"><div class="label">WARN</div><div class="value">$warn</div></div>
      <div class="card skip"><div class="label">SKIP</div><div class="value">$skip</div></div>
      <div class="card score"><div class="label">Score</div><div class="value">${scorePct}%</div></div>
    </div>

    <div class="overall $overallClass">OVERALL: $overall</div>

    <table>
      <thead>
        <tr>
          <th>Category</th>
          <th>Check</th>
          <th>Status</th>
          <th>Detail</th>
        </tr>
      </thead>
      <tbody>
$($rows -join "`n")
      </tbody>
    </table>

    <footer>
      This report is generated by <code>09-Security-Dashboard.ps1</code>.<br />
      Mode: <strong>READ-ONLY</strong> — does not change Active Directory, DHCP, DNS, shares, GPO, or project scripts.<br />
      FAIL = must fix &middot; WARN = works but not ideal / incomplete &middot; SKIP = could not run this check on this host.
    </footer>
  </div>
</body>
</html>
"@

try {
    $dir = Split-Path -Parent $ReportPath
    if ($dir -and -not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    Set-Content -Path $ReportPath -Value $html -Encoding UTF8
    Write-Host ''
    Write-Host "[OK] HTML report: $ReportPath" -ForegroundColor Green

    if ($OpenReport) {
        try {
            Start-Process $ReportPath
        }
        catch {
            Write-Host "[!] HTML yazildi amma acila bilmedi (Server Core-da normaldir). Fayli baska PC-ye kocurun." -ForegroundColor Yellow
        }
    }
    else {
        Write-Host "     Acmaq ucun: Start-Process `"$ReportPath`"" -ForegroundColor DarkGray
        Write-Host "     ve ya: .\09-Security-Dashboard.ps1 -OpenReport" -ForegroundColor DarkGray
    }
}
catch {
    Write-Host "[X] HTML yazila bilmedi: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host ''

if ($fail -gt 0) {
    exit 1
}
exit 0
