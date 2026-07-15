# B17 System Admin Final Project - Shared Configuration
# Bu fayli diger skriptler dot-source edir

$script:ProjectConfig = [ordered]@{
    DomainName           = 'b17son.local'
    DomainNetBIOS        = 'B17SON'
    SafeModePassword     = 'P@ssw0rd123!'   # Oz parolunuzla deyisin
    AdminPassword        = 'P@ssw0rd123!'   # Oz parolunuzla deyisin

    ServerIP             = '192.168.10.10'
    SubnetMask           = '255.255.255.0'
    Gateway              = '192.168.10.1'
    DhcpStart            = '192.168.10.51'
    DhcpEnd              = '192.168.10.150'

    ShareRoot            = 'C:\Shared'
    ShareName            = 'Shared'

    HrOuName             = 'HR'
    SmmOuName            = 'SMM'
    HrGroupName          = 'HR_users'
    SmmGroupName         = 'SMM_users'
    HrUserName           = 'HR'
    SmmUserName          = 'SMM'
    HrClientName         = 'HR1'
    SmmClientName        = 'SMM1'
    DefaultUserPassword  = 'P@ssw0rd123!'

    HrGpoName            = 'GPO_HR_Block_CommandPrompt'
    SmmGpoName           = 'GPO_SMM_Allow_CommandPrompt'
}

function Get-DomainDistinguishedName {
    param([string]$DomainName = $script:ProjectConfig.DomainName)
    ($DomainName.Split('.') | ForEach-Object { "DC=$_" }) -join ','
}

function Test-IsDomainController {
    try {
        $role = (Get-WmiObject -Class Win32_ComputerSystem).DomainRole
        return $role -ge 4
    }
    catch {
        return $false
    }
}

function Write-Step {
    param([string]$Message)
    Write-Host "`n=== $Message ===" -ForegroundColor Cyan
}

function Write-Ok {
    param([string]$Message)
    Write-Host "[OK] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Host "[!] $Message" -ForegroundColor Yellow
}

function Write-Err {
    param([string]$Message)
    Write-Host "[X] $Message" -ForegroundColor Red
}