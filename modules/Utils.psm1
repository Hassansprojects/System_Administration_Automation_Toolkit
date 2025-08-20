
# Utils.psm1 - common helpers
Set-StrictMode -Version Latest

function Test-IsAdmin {
    try {
        $wid = [System.Security.Principal.WindowsIdentity]::GetCurrent()
        $prp = New-Object System.Security.Principal.WindowsPrincipal($wid)
        return $prp.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
        return $false
    }
}

function Write-Color {
    param(
        [Parameter(Mandatory)][string]$Message,
        [ValidateSet('Info','Warn','Error','Success')]$Level='Info'
    )
    switch ($Level) {
        'Info'    { $color = 'Cyan' }
        'Warn'    { $color = 'Yellow' }
        'Error'   { $color = 'Red' }
        'Success' { $color = 'Green' }
    }
    Write-Host "[$Level] $Message" -ForegroundColor $color
}

function Read-Json {
    param([Parameter(Mandatory)][string]$Path)
    if (Test-Path -LiteralPath $Path) {
        try {
            return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
        } catch {
            Write-Color "Failed to parse JSON at $Path. $_" -Level Error
            return $null
        }
    } else {
        Write-Color "Config file not found: $Path" -Level Warn
        return $null
    }
}

function Ensure-Path {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }
}

Export-ModuleMember -Function Test-IsAdmin, Write-Color, Read-Json, Ensure-Path
