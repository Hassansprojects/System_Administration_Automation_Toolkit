# System Administration Automation Toolkit — Windows Demo

A portable PowerShell toolkit that shows off **user provisioning**, **permissions**, **backups**, and **inventory/audit** on Windows — with logging, JSON configs, and a safe one-click demo.

> **No installs required.** Works with built-in Windows PowerShell (5.1+). Admin rights are only needed for user creation, group edits, scheduled tasks, and system-wide ACLs.

---

## Quick Start (Demo in under 1 minute)

1. **Unblock scripts** (first run only): Right–click the zip → Extract. Then in PowerShell, run:
   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   .\Start-Toolkit.ps1
   ```
2. Choose **`1) Quick Safe Demo`**. It creates sample files in `DemoData\Source`, backs them up to `DemoData\Backup`, and makes a ZIP — all without admin.

---

## What’s inside

- `Start-Toolkit.ps1` — Menu UI + transcript logging
- `modules\Backup.psm1` — High-speed backups using **Robocopy** (optional ZIP)
- `modules\Permissions.psm1` — Grant NTFS rights + permission reports
- `modules\Provisioning.psm1` — Local user creation + role application from JSON
- `modules\Inventory.psm1` — System audit (OS, CPU, RAM, disks, net, apps, services)
- `config\roles.json` — Example role templates (local groups + folder ACLs)
- `config\backup.json` — Example backup jobs

---

## Common Tasks

### Run a one-off backup
```
2) Backup a folder now
```
You’ll be prompted for source/destination and whether to compress after copy.

### Create a user (Admin)
```
6) Create local user (Admin)
```
Provide username, password, full name, description, and optional local groups.

### Apply a role (Admin for groups/ACLs)
```
7) Apply role to user from roles.json
```
Edits group membership and applies folder permissions defined in `config\roles.json`.

### Schedule a daily backup (Admin)
```
5) Schedule a daily backup (Admin)
```
Creates a Windows Scheduled Task that runs a backup each day at your chosen time.

### Generate inventory report
```
3) Generate Inventory report
```
Saves a JSON report under `reports\` with OS/CPU/RAM/disks/network/apps/services.

### Get permissions report
```
4) Permissions report for a path
```
Exports a CSV of the ACLs for the specified path into `reports\`.

---

## Notes

- Run PowerShell **as Administrator** for user management, group edits, scheduled tasks, or system-wide ACL changes.
- Backups use **Robocopy** with safe defaults (`/E /Z /R:1 /W:1 /MT:8 /XJ /XA:SH`) and can optionally zip the result.
- All runs are **transcript-logged** under `logs\`.
- Edit `config\roles.json` and `config\backup.json` to fit your environment.

Enjoy!