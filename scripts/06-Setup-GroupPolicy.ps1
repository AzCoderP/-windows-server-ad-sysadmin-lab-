#Requires -RunAsAdministrator
# Addim 11: HR-da CMD blokla, SMM-da aciq qalsin

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

Import-Module ActiveDirectory
Import-Module GroupPolicy

$hrGpoName  = $cfg.HrGpoName
$smmGpoName = $cfg.SmmGpoName
$hrOuDn     = "OU=$($cfg.HrOuName),$((Get-ADDomain).DistinguishedName)"
$smmOuDn    = "OU=$($cfg.SmmOuName),$((Get-ADDomain).DistinguishedName)"

# User Configuration\Policies\Administrative Templates\System
# Prevent access to the command prompt
$cmdPromptKey = 'HKCU\Software\Policies\Microsoft\Windows\System'
$cmdPromptValue = 'DisableCMD'

function Ensure-Gpo {
    param([string]$Name)
    $gpo = Get-GPO -Name $Name -ErrorAction SilentlyContinue
    if (-not $gpo) {
        $gpo = New-GPO -Name $Name
        Write-Ok "GPO yaradildi: $Name"
    }
    else {
        Write-Ok "GPO artiq movcuddur: $Name"
    }
    return $gpo
}

function Set-CmdBlockPolicy {
    param(
        [Microsoft.GroupPolicy.Gpo]$Gpo,
        [ValidateSet('Block', 'Allow')]
        [string]$Mode
    )

    $report = [xml](Get-GPOReport -Guid $Gpo.Id -ReportType Xml)
    $value = if ($Mode -eq 'Block') { '2' } else { '0' }

    Set-GPRegistryValue `
        -Guid $Gpo.Id `
        -Key $cmdPromptKey `
        -ValueName $cmdPromptValue `
        -Type DWord `
        -Value $value

    Write-Ok "$($Gpo.DisplayName): CMD = $Mode (DisableCMD=$value)"
}

Write-Step "HR GPO - CMD bloklanir"
$hrGpo = Ensure-Gpo -Name $hrGpoName
Set-CmdBlockPolicy -Gpo $hrGpo -Mode 'Block'
New-GPLink -Name $hrGpoName -Target $hrOuDn -LinkEnabled Yes -ErrorAction SilentlyContinue | Out-Null
if (-not (Get-GPInheritance -Target $hrOuDn).GpoLinks.Name -contains $hrGpoName) {
    New-GPLink -Name $hrGpoName -Target $hrOuDn -LinkEnabled Yes
}
Write-Ok "HR GPO OU-ya baglandi"

Write-Step "SMM GPO - CMD aciq"
$smmGpo = Ensure-Gpo -Name $smmGpoName
Set-CmdBlockPolicy -Gpo $smmGpo -Mode 'Allow'
New-GPLink -Name $smmGpoName -Target $smmOuDn -LinkEnabled Yes -ErrorAction SilentlyContinue | Out-Null
if (-not (Get-GPInheritance -Target $smmOuDn).GpoLinks.Name -contains $smmGpoName) {
    New-GPLink -Name $smmGpoName -Target $smmOuDn -LinkEnabled Yes
}
Write-Ok "SMM GPO OU-ya baglandi"

Write-Step "Yoxlama"
Get-GPO -All | Where-Object DisplayName -like 'GPO_*' | Format-Table DisplayName, GpoStatus
Get-GPInheritance -Target $hrOuDn  | Select-Object -ExpandProperty GpoLinks | Format-Table DisplayName, Enabled
Get-GPInheritance -Target $smmOuDn | Select-Object -ExpandProperty GpoLinks | Format-Table DisplayName, Enabled

Write-Warn "Client-larda policy tətbiqi ucun: gpupdate /force"