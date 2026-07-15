#Requires -RunAsAdministrator
# HR1 ve SMM1 kompüterlerini uygun OU-ya dasiyir (domain-e qosulduqdan sonra)

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

Import-Module ActiveDirectory

$domainDn = (Get-ADDomain).DistinguishedName
$hrOu  = "OU=$($cfg.HrOuName),$domainDn"
$smmOu = "OU=$($cfg.SmmOuName),$domainDn"

function Move-ClientComputer {
    param(
        [string]$ComputerName,
        [string]$TargetOu
    )

    $computer = Get-ADComputer -Filter "Name -eq '$ComputerName'" -ErrorAction SilentlyContinue
    if (-not $computer) {
        Write-Warn "Kompüter tapilmadi (henuz domain-e qosulmayib?): $ComputerName"
        return
    }

    if ($computer.DistinguishedName -like "*,$TargetOu") {
        Write-Ok "$ComputerName artiq duz OU-dadir"
        return
    }

    Move-ADObject -Identity $computer.DistinguishedName -TargetPath $TargetOu
    Write-Ok "$ComputerName -> $TargetOu"
}

Write-Step "Client kompüterleri OU-ya dasinir"
Move-ClientComputer -ComputerName $cfg.HrClientName  -TargetOu $hrOu
Move-ClientComputer -ComputerName $cfg.SmmClientName -TargetOu $smmOu

Get-ADComputer -Filter * -SearchBase $hrOu  | Select-Object Name, DistinguishedName
Get-ADComputer -Filter * -SearchBase $smmOu | Select-Object Name, DistinguishedName