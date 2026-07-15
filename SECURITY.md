# Security policy

## This is a lab project

This repository is an **educational Windows domain lab**. It is not production software.

- Default credentials in `scripts/00-Config.ps1` are **intentionally simple lab values**.
- Run all scripts only inside an **isolated virtual network**.
- Do **not** expose the lab DC or clients to the public internet.
- Do **not** reuse lab passwords on personal, school, or company accounts.

## Reporting issues

If you find a documentation mistake or a script bug, open a GitHub Issue on this repository.

## Recommended hardening for demos

1. Change every password in `00-Config.ps1` before recording videos.
2. Prefer prompt-based secrets for any shared demo machine.
3. Snapshot VMs before major changes; revert after demos.
