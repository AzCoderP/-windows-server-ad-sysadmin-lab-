#Requires -RunAsAdministrator
# Addim 6, 9: Shared share + HR/SMM folder permissions

. "$PSScriptRoot\00-Config.ps1"
$cfg = $script:ProjectConfig

$hrPath  = Join-Path $cfg.ShareRoot 'HR'
$smmPath = Join-Path $cfg.ShareRoot 'SMM'

Write-Step "Qovluqlar yaradilir"
New-Item -Path $hrPath -ItemType Directory -Force | Out-Null
New-Item -Path $smmPath -ItemType Directory -Force | Out-Null
Write-Ok "$($cfg.ShareRoot)\HR ve $($cfg.ShareRoot)\SMM yaradildi"

Write-Step "SMB share: $($cfg.ShareName)"
if (-not (Get-SmbShare -Name $cfg.ShareName -ErrorAction SilentlyContinue)) {
    New-SmbShare -Name $cfg.ShareName -Path $cfg.ShareRoot -FullAccess 'BUILTIN\Administrators'
    Write-Ok "Share yaradildi: \\$env:COMPUTERNAME\$($cfg.ShareName)"
}
else {
    Write-Ok "Share artiq movcuddur"
}

function Set-DepartmentAcl {
    param(
        [string]$Path,
        [string]$GroupName,
        [string]$OtherGroupName
    )

    $acl = Get-Acl $Path
    $acl.SetAccessRuleProtection($true, $false)

    $inheritFlags = [System.Security.AccessControl.InheritanceFlags]::ContainerInherit, `
        [System.Security.AccessControl.InheritanceFlags]::ObjectInherit
    $propFlags = [System.Security.AccessControl.PropagationFlags]::None

    $rules = @(
        [System.Security.AccessControl.FileSystemAccessRule]::new(
            'BUILTIN\Administrators',
            [System.Security.AccessControl.FileSystemRights]::FullControl,
            $inheritFlags,
            $propFlags,
            [System.Security.AccessControl.AccessControlType]::Allow
        ),
        [System.Security.AccessControl.FileSystemAccessRule]::new(
            "$($cfg.DomainNetBIOS)\$GroupName",
            [System.Security.AccessControl.FileSystemRights]::Modify,
            $inheritFlags,
            $propFlags,
            [System.Security.AccessControl.AccessControlType]::Allow
        )
    )

    $acl.Access | ForEach-Object { $acl.RemoveAccessRule($_) | Out-Null }
    foreach ($rule in $rules) {
        $acl.AddAccessRule($rule)
    }

    Set-Acl -Path $Path -AclObject $acl
    Write-Ok "NTFS icazeleri: $Path -> yalniz $GroupName (+ Administrators)"
}

Write-Step "NTFS icazeleri tətbiq edilir"
Set-DepartmentAcl -Path $hrPath  -GroupName $cfg.HrGroupName  -OtherGroupName $cfg.SmmGroupName
Set-DepartmentAcl -Path $smmPath -GroupName $cfg.SmmGroupName -OtherGroupName $cfg.HrGroupName

Write-Step "Yoxlama"
Get-SmbShare -Name $cfg.ShareName | Format-List Name, Path, Description
Get-Acl $hrPath  | Select-Object -ExpandProperty Access | Format-Table IdentityReference, FileSystemRights, AccessControlType
Get-Acl $smmPath | Select-Object -ExpandProperty Access | Format-Table IdentityReference, FileSystemRights, AccessControlType