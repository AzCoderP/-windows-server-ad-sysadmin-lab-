# Windows Server System Administration Lab

### Enterprise Active Directory Domain — PowerShell-Automated

[![Windows Server](https://img.shields.io/badge/Windows%20Server-2019%20Core-blue)](https://www.microsoft.com/windows-server)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)](https://learn.microsoft.com/powershell/)
[![Active Directory](https://img.shields.io/badge/Active%20Directory-Domain%20Services-0078D4)](https://learn.microsoft.com/windows-server/identity/ad-ds/)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

> **Portfolio project** for System Administrator / IT Infrastructure internship applications  
> (e.g. Baykar, defense/aerospace IT, SOC support, enterprise Windows environments)

This repository documents a complete **company-like Windows domain** built from scratch in a virtual lab: Domain Controller, DHCP, DNS policy controls, OU structure, security groups, NTFS file shares, FSRM file screening, and Group Policy — with **repeatable PowerShell automation**.

---

## Why this project matters (interview angle)

Recruiters and technical interviewers (Baykar-style IT / system teams) look for people who can:

| Skill they want | What this project proves |
|-----------------|---------------------------|
| Build identity infrastructure | Forest + domain `b17son.local` on Windows Server Core |
| Automate instead of clicking only | Numbered PowerShell scripts for every major step |
| Network services | Static DC IP, DHCP scope, DNS options |
| Security mindset | Least-privilege NTFS, DNS sinkhole, GPO lockdown, FSRM blocks |
| Document & verify | CLI checklists + verification script |
| Reproduce environments | Config-driven setup (`00-Config.ps1`) |

**One-sentence pitch:**  
*“I designed and automated a small enterprise AD domain with departmental isolation, network services, and policy enforcement — the same building blocks used in real company IT.”*

---

## Lab architecture

```
                    ┌─────────────────────────────────────┐
                    │   Windows Server 2019 Core (DC1)    │
                    │   IP: 192.168.10.10                  │
                    │   Roles: AD DS · DNS · DHCP · FSRM  │
                    │   Share: \\DC1\Shared\{HR,SMM}      │
                    └──────────────┬──────────────────────┘
                                   │  domain: b17son.local
              ┌────────────────────┼────────────────────┐
              │                    │                    │
     ┌────────▼────────┐  DHCP 192.168.10.51–150  ┌─────▼──────────┐
     │  Client HR1     │◄────────────────────────►│  Client SMM1   │
     │  OU: HR         │                          │  OU: SMM       │
     │  User: HR       │                          │  User: SMM     │
     │  GPO: CMD block │                          │  GPO: CMD OK   │
     └─────────────────┘                          └────────────────┘
```

### Design goals (business scenario)

| Department | Folder access | Command Prompt | Media files |
|------------|---------------|----------------|-------------|
| **HR** | Only `Shared\HR` | Blocked via GPO | Blocked (FSRM: jpg/png/mp4) |
| **SMM** | Only `Shared\SMM` | Allowed | Blocked (FSRM: jpg/png/mp4) |

DNS sinkhole: `youtube.com` / `www.youtube.com` → `0.0.0.0` (company policy demo).

---

## What was implemented

1. **Domain Controller** — AD DS forest `b17son.local` on Server Core  
2. **Domain name & NetBIOS** — `b17son.local` / `B17SON`  
3. **Two domain-joined clients** — `HR1`, `SMM1`  
4. **DHCP Server** — scope `192.168.10.51–150`, DNS + gateway options  
5. **DNS + content control** — primary zone sinkhole for YouTube  
6. **SMB share** — `C:\Shared` with `HR` and `SMM` subfolders  
7. **Security groups** — `HR_users`, `SMM_users`  
8. **Organizational Units** — `HR`, `SMM`  
9. **NTFS permissions** — each group only its own folder (least privilege)  
10. **FSRM** — quotas + file screen blocking images/video  
11. **Group Policy** — HR: block CMD · SMM: allow CMD  

---

## Repository structure

```
b16-sysadmin-project/
├── README.md                          ← you are here
├── LICENSE
├── scripts/                           ← automation (main value for GitHub)
│   ├── 00-Config.ps1                  ← single source of truth (IPs, names, domain)
│   ├── 01-Install-DomainController.ps1
│   ├── 02-Install-DHCP-DNS.ps1
│   ├── 03-Setup-AD-Structure.ps1
│   ├── 04-Setup-FileShare-Permissions.ps1
│   ├── 05-Setup-FSRM.ps1
│   ├── 06-Setup-GroupPolicy.ps1
│   ├── 07-Move-Clients-To-OU.ps1
│   ├── 08-Verify-Project.ps1          ← automated checks
│   ├── Join-Domain-Client.ps1
│   └── Run-All-ServerSetup.ps1        ← post-DC orchestration
├── Project-Steps-CLI-Commands.txt     ← step-by-step CLI proof
├── CLI-Commands-Reference-AZ-EN.txt   ← bilingual command reference
├── LAYIHE-TAM-IZAH.txt / .pdf / .html ← full project explanation (AZ)
├── HR1-Yoxlama-Siyahisi.*             ← client verification checklist
└── B17SON-Layihe-Teqdimat.pptx        ← presentation deck
```

---

## Quick start (reproduce the lab)

### Requirements

| Component | Spec |
|-----------|------|
| Hypervisor | VMware Workstation / Hyper-V / VirtualBox |
| Server VM | Windows Server 2019 **Core** (or Desktop Experience) |
| Client VMs | Windows 10/11 **Pro** (Home cannot join a domain) × 2 |
| Network | Isolated NAT or host-only: `192.168.10.0/24` |
| Privileges | Local Administrator on server & clients |

> **VMware tip:** If you use NAT, disable the built-in DHCP on that VMnet so **your** Windows DHCP server hands out addresses.

### Execution order

```powershell
# On DC (elevated PowerShell), after copying scripts folder:

# 1) Edit lab passwords / names if needed
notepad .\scripts\00-Config.ps1

# 2) Promote to Domain Controller (reboots)
.\scripts\01-Install-DomainController.ps1

# 3) After reboot — remaining server roles + AD objects + shares + GPO + FSRM
.\scripts\Run-All-ServerSetup.ps1

# 4) On each client: join domain
.\scripts\Join-Domain-Client.ps1

# 5) On DC: move computer accounts into correct OUs
.\scripts\07-Move-Clients-To-OU.ps1

# 6) Verify everything
.\scripts\08-Verify-Project.ps1
```

### Lab parameters (default)

| Setting | Value |
|---------|--------|
| Domain | `b17son.local` |
| DC IP | `192.168.10.10/24` |
| Gateway | `192.168.10.1` |
| DHCP | `192.168.10.51` – `192.168.10.150` |
| Share | `\\DC1\Shared` → `HR`, `SMM` |

> **Security note:** Default passwords in `00-Config.ps1` are **lab-only**. Never reuse them on real systems. Change them before any demo network that is not fully isolated.

---

## Skills demonstrated

- **Active Directory DS** — forest/domain, OUs, users, security groups  
- **DNS** — AD-integrated DNS, policy-style sinkhole zones  
- **DHCP** — scopes, options (router, DNS, domain name)  
- **File Services** — SMB shares, **NTFS ACL** design  
- **FSRM** — quotas and file screens  
- **Group Policy** — OU-linked GPOs, user lockdown  
- **PowerShell** — config modules, idempotent-style steps, verification  
- **Virtualization & networking** — multi-VM lab topology  

---

## Verification ideas (what to show in an interview)

1. `Get-ADDomain` / `Get-ADUser` / `Get-ADGroupMember`  
2. Client has DHCP lease from DC; `ipconfig /all` shows domain DNS  
3. `Resolve-DnsName youtube.com` → `0.0.0.0`  
4. HR user cannot open `\\DC1\Shared\SMM`; SMM cannot open HR  
5. Dropping `.jpg` into share is blocked by FSRM  
6. HR: `cmd.exe` blocked; SMM: `cmd.exe` works  
7. Run `08-Verify-Project.ps1` and show green checks  

Optional: add a `docs/screenshots/` folder with 6–8 images (DC roles, ADUC, share ACLs, GPO, client domain join). Screenshots make the repo **much** stronger for HR screens.

---

## Documentation map

| File | Audience |
|------|----------|
| `README.md` | Recruiters / GitHub visitors (EN) |
| `LAYIHE-TAM-IZAH.*` | Full story in Azerbaijani |
| `Project-Steps-CLI-Commands.txt` | “I ran these commands” proof |
| `scripts/*.ps1` | Automation + how I think as an admin |
| `B17SON-Layihe-Teqdimat.pptx` | Presentation |

---

## Roadmap (optional upgrades for “best of the best” GitHub)

- [ ] English screenshots + short GIF of verification  
- [ ] Replace lab passwords with `Read-Host -AsSecureString` prompts  
- [ ] Add `docs/ARCHITECTURE.md` with IP plan and traffic flow  
- [ ] Ansible/WinRM remote run notes (advanced)  
- [ ] Second DC + backup/restore story (AD resilience)  
- [ ] Centralized logging / Windows Event Forwarding demo  

---

## Author

**Polad** — System Administration / IT Network student project  

Built as a final system administrator lab; published as a public portfolio for internship programs.

---

## License

MIT — see [LICENSE](LICENSE). Lab content is educational; use at your own risk in isolated environments only.
