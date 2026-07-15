#Requires -RunAsAdministrator
# Addim 7-8: OU, Security Groups, Users

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

Import-Module ActiveDirectory

$domainDn = (Get-ADDomain).DistinguishedName

function Ensure-OU {
    param([string]$Name, [string]$ParentDn)
    $ouPath = "OU=$Name,$ParentDn"
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouPath'" -ErrorAction SilentlyContinue)) {
        New-ADOrganizationalUnit -Name $Name -Path $ParentDn -ProtectedFromAccidentalDeletion $false
        Write-Ok "OU yaradildi: $Name"
    }
    else {
        Write-Ok "OU artiq movcuddur: $Name"
    }
    return $ouPath
}

function Ensure-Group {
    param([string]$Name, [string]$Path)
    if (-not (Get-ADGroup -Filter "SamAccountName -eq '$Name'" -ErrorAction SilentlyContinue)) {
        New-ADGroup -Name $Name -SamAccountName $Name -GroupScope Global -GroupCategory Security -Path $Path
        Write-Ok "Qrup yaradildi: $Name"
    }
    else {
        Write-Ok "Qrup artiq movcuddur: $Name"
    }
}

function Ensure-User {
    param(
        [string]$Name,
        [string]$Path,
        [string]$Password
    )
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$Name'" -ErrorAction SilentlyContinue)) {
        $secure = ConvertTo-SecureString $Password -AsPlainText -Force
        New-ADUser `
            -Name $Name `
            -SamAccountName $Name `
            -UserPrincipalName "$Name@$($cfg.DomainName)" `
            -Path $Path `
            -AccountPassword $secure `
            -Enabled $true `
            -PasswordNeverExpires $true
        Write-Ok "Istifadeci yaradildi: $Name"
    }
    else {
        Write-Ok "Istifadeci artiq movcuddur: $Name"
    }
}

Write-Step "OU-lar yaradilir"
$hrOu = Ensure-OU -Name $cfg.HrOuName -ParentDn $domainDn
$smmOu = Ensure-OU -Name $cfg.SmmOuName -ParentDn $domainDn

Write-Step "Security Groups yaradilir"
Ensure-Group -Name $cfg.HrGroupName -Path $hrOu
Ensure-Group -Name $cfg.SmmGroupName -Path $smmOu

Write-Step "Istifadəciler yaradilir"
Ensure-User -Name $cfg.HrUserName -Path $hrOu -Password $cfg.DefaultUserPassword
Ensure-User -Name $cfg.SmmUserName -Path $smmOu -Password $cfg.DefaultUserPassword

Write-Step "Qrup uzvluyu"
Add-ADGroupMember -Identity $cfg.HrGroupName -Members $cfg.HrUserName -ErrorAction SilentlyContinue
Add-ADGroupMember -Identity $cfg.SmmGroupName -Members $cfg.SmmUserName -ErrorAction SilentlyContinue
Write-Ok "HR -> $($cfg.HrGroupName), SMM -> $($cfg.SmmGroupName)"

Write-Step "AD strukturu"
Get-ADOrganizationalUnit -Filter * | Select-Object Name, DistinguishedName | Format-Table -AutoSize
Get-ADGroup -Filter "Name -like '*_Users'" | Select-Object Name, DistinguishedName | Format-Table -AutoSize
Get-ADUser -Filter * | Select-Object Name, SamAccountName, DistinguishedName | Format-Table -AutoSize

Write-Warn "Client kompüterleri (HR1, SMM1) domain-e qosulduqdan sonra onlari uygun OU-ya dasiyin:"
Write-Host "  Move-ADObject -Identity (Get-ADComputer HR1).DistinguishedName -TargetPath '$hrOu'"
Write-Host "  Move-ADObject -Identity (Get-ADComputer SMM1).DistinguishedName -TargetPath '$smmOu'"