
# Provisioning.psm1 - user and role management
Set-StrictMode -Version Latest

function New-LocalUserSafe {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)][string]$UserName,
        [Parameter(Mandatory)][string]$PasswordPlain,
        [string]$FullName='',
        [string]$Description='',
        [string[]]$Groups=@()
    )
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) { throw "Administrator privileges are required to create local users." }

    $hasNewLocalUser = Get-Command -Name New-LocalUser -ErrorAction SilentlyContinue
    if ($hasNewLocalUser) {
        $sec = ConvertTo-SecureString $PasswordPlain -AsPlainText -Force
        if ($PSCmdlet.ShouldProcess($UserName,"Create local user")) {
            New-LocalUser -Name $UserName -Password $sec -FullName $FullName -Description $Description -PasswordNeverExpires | Out-Null
            foreach ($g in $Groups) { try { Add-LocalGroupMember -Group $g -Member $UserName } catch {} }
            Write-Host "Created user $UserName."
        }
    } else {
        if ($PSCmdlet.ShouldProcess($UserName,"Create local user (legacy)")) {
            & net user $UserName $PasswordPlain /add | Out-Null
            foreach ($g in $Groups) { & net localgroup $g $UserName /add | Out-Null }
            Write-Host "Created user $UserName (legacy)."
        }
    }
}

function Apply-RoleFromConfig {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)][string]$RoleName,
        [Parameter(Mandatory)][string]$UserName,
        [Parameter(Mandatory)][string]$ConfigPath
    )
    if (-not (Test-Path -LiteralPath $ConfigPath)) { throw "Role config not found: $ConfigPath" }
    $cfg = Get-Content -Raw -LiteralPath $ConfigPath | ConvertFrom-Json
    $role = $cfg.roles | Where-Object { $_.name -eq $RoleName }
    if (-not $role) { throw "Role '$RoleName' not found in config." }

    if ($role.localGroups) {
        foreach ($g in $role.localGroups) {
            try {
                Add-LocalGroupMember -Group $g -Member $UserName -ErrorAction Stop
                Write-Host "Added $UserName to local group '$g'"
            } catch {
                Write-Host "Failed to add to '$g' (do you have admin?). $_" -ForegroundColor Yellow
            }
        }
    }
    if ($role.folderPermissions) {
        foreach ($fp in $role.folderPermissions) {
            try {
                $access = if ($fp.rights) { $fp.rights } else { 'M' }
                & icacls "`"$($fp.path)`"" /grant ("{0}:(OI)(CI){1}" -f $UserName, $access) /T | Out-Null
                Write-Host "Granted $access on $($fp.path) to $UserName"
            } catch {
                Write-Host "Failed to set permissions on $($fp.path). $_" -ForegroundColor Yellow
            }
        }
    }
}

Export-ModuleMember -Function New-LocalUserSafe, Apply-RoleFromConfig
