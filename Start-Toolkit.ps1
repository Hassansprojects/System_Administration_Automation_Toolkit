
<# 
System Administration Automation Toolkit (Windows Demo)
Run with: Right-click PowerShell -> "Run with PowerShell" OR:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Start-Toolkit.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$Base = Split-Path -Parent $PSCommandPath
$modules = Join-Path $Base 'modules'
$config  = Join-Path $Base 'config'
$logs    = Join-Path $Base 'logs'
$reports = Join-Path $Base 'reports'
$demo    = Join-Path $Base 'DemoData'

# Ensure dirs
foreach ($d in @($modules,$config,$logs,$reports,$demo)) { if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d | Out-Null } }

# Import modules
Import-Module (Join-Path $modules 'Utils.psm1') -Force
Import-Module (Join-Path $modules 'Backup.psm1') -Force
Import-Module (Join-Path $modules 'Permissions.psm1') -Force
Import-Module (Join-Path $modules 'Provisioning.psm1') -Force
Import-Module (Join-Path $modules 'Inventory.psm1') -Force

$ts = Get-Date -Format 'yyyyMMdd_HHmmss'
$TranscriptPath = Join-Path $logs "Transcript_$ts.txt"
Start-Transcript -Path $TranscriptPath | Out-Null

$IsAdmin = Test-IsAdmin
Write-Color "System Administration Automation Toolkit (Demo)" -Level Info
Write-Host ("Running as: {0}\{1}  | Admin: {2}" -f $env:USERDOMAIN,$env:USERNAME,$IsAdmin)

$rolesPath  = Join-Path $config 'roles.json'
$backupPath = Join-Path $config 'backup.json'

function Show-Menu {
    Clear-Host
    Write-Host "=== System Administration Automation Toolkit ===" -ForegroundColor Magenta
    Write-Host "1) Quick Safe Demo (no admin needed)"
    Write-Host "2) Backup a folder now"
    Write-Host "3) Generate Inventory report"
    Write-Host "4) Permissions report for a path"
    Write-Host "5) Schedule a daily backup (Admin)"
    Write-Host "6) Create local user (Admin)"
    Write-Host "7) Apply role to user from roles.json (Admin for groups/ACLs)"
    Write-Host "8) Open logs folder"
    Write-Host "9) Open reports folder"
    Write-Host "0) Exit"
    Write-Host ""
}

function Pause-Enter { Write-Host ""; Read-Host "Press Enter to continue" | Out-Null }

do {
    Show-Menu
    $choice = Read-Host "Choose an option"
    try {
        switch ($choice) {
            '1' {
                # Safe demo: create sample files and back them up
                $src = Join-Path $demo 'Source'
                $dst = Join-Path $demo 'Backup'
                if (-not (Test-Path $src)) { New-Item -ItemType Directory -Path $src | Out-Null }
                1..5 | ForEach-Object { "Demo file $_ - $(Get-Date)" | Out-File (Join-Path $src ("file$_.txt")) -Encoding utf8 }
                Write-Color "Created demo files at $src" -Level Success
                Invoke-Backup -Source $src -Destination $dst -Compress
                Write-Color "Demo backup complete -> $dst" -Level Success
                Pause-Enter
            }
            '2' {
                $source = Read-Host "Enter source folder path"
                $dest = Read-Host "Enter destination folder path"
                $zip = Read-Host "Compress after copy? (y/n)"
                Invoke-Backup -Source $source -Destination $dest -Compress:($zip -match 'y')
                Pause-Enter
            }
            '3' {
                $out = Get-SystemInventory
                Write-Color "Inventory saved: $out" -Level Success
                Pause-Enter
            }
            '4' {
                $p = Read-Host "Enter path to report permissions for"
                $csv = Get-PermissionsReport -Path $p
                Write-Color "Report saved to $csv" -Level Success
                Pause-Enter
            }
            '5' {
                if (-not $IsAdmin) { Write-Color "Please run PowerShell as Administrator to create scheduled tasks." -Level Warn; Pause-Enter; break }
                $source = Read-Host "Source folder to back up"
                $dest = Read-Host "Destination folder"
                $time = Read-Host "Daily time (HH:mm, 24h)"
                $script = Join-Path $Base 'Start-Toolkit.ps1'
                $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -Command `"Import-Module `'$modules\Backup.psm1`'; Invoke-Backup -Source `'$source`' -Destination `'$dest`'`""
                $hour,$minute = $time.Split(':')
                $trigger = New-ScheduledTaskTrigger -Daily -At ([datetime]::Today.AddHours([int]$hour).AddMinutes([int]$minute).TimeOfDay)
                $taskName = "SysAdminToolkit_DailyBackup"
                Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -RunLevel Highest -Force | Out-Null
                Write-Color "Scheduled daily backup task '$taskName' at $time" -Level Success
                Pause-Enter
            }
            '6' {
                if (-not $IsAdmin) { Write-Color "Run as Administrator to create users." -Level Warn; Pause-Enter; break }
                $u = Read-Host "New username"
                $p = Read-Host "Password (will be stored as secure string during creation)"
                $fn = Read-Host "Full name"
                $desc = Read-Host "Description"
                $groups = Read-Host "Comma-separated local groups (optional)"
                $gs = @()
                if ($groups) { $gs = $groups.Split(',').Trim() }
                New-LocalUserSafe -UserName $u -PasswordPlain $p -FullName $fn -Description $desc -Groups $gs
                Pause-Enter
            }
            '7' {
                if (-not (Test-Path $rolesPath)) { Write-Color "roles.json not found at $rolesPath" -Level Warn; Pause-Enter; break }
                $role = Read-Host "Role name (per roles.json)"
                $user = Read-Host "Target username"
                Apply-RoleFromConfig -RoleName $role -UserName $user -ConfigPath $rolesPath
                Pause-Enter
            }
            '8' { ii $logs; Pause-Enter }
            '9' { ii $reports; Pause-Enter }
            '0' {
                Write-Color "Exiting. Transcript at $TranscriptPath" -Level Info
                Stop-Transcript | Out-Null
                break
            }
            default { Write-Color "Invalid choice." -Level Warn; Pause-Enter }
        }
    } catch {
        Write-Color "Error: $_" -Level Error
        Pause-Enter
    }
} while ($true)
