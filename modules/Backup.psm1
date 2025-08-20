
# Backup.psm1 - backup helpers
Set-StrictMode -Version Latest

function Invoke-Backup {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Destination,
        [switch]$Compress
    )
    if (-not (Test-Path -LiteralPath $Source)) {
        throw "Source not found: $Source"
    }
    if (-not (Test-Path -LiteralPath $Destination)) {
        New-Item -ItemType Directory -Path $Destination | Out-Null
    }
    $ts = Get-Date -Format 'yyyyMMdd_HHmmss'
    $logFile = Join-Path -Path (Join-Path $PSScriptRoot '..\logs') -ChildPath "Backup_$ts.log"
    $roboArgs = @(
        "`"$Source`"",
        "`"$Destination`"",
        '/E','/Z','/R:1','/W:1','/NFL','/NDL','/NP','/MT:8','/XJ','/XA:SH'
    )
    if ($PSCmdlet.ShouldProcess("$Destination","Backup from $Source")) {
        Write-Host "Running: robocopy $($roboArgs -join ' ')" -ForegroundColor DarkGray
        $proc = Start-Process -FilePath 'robocopy.exe' -ArgumentList $roboArgs -Wait -NoNewWindow -PassThru -RedirectStandardOutput $logFile
        Write-Host "Robocopy exit code: $($proc.ExitCode). Log: $logFile"
        if ($Compress) {
            $zipPath = Join-Path (Split-Path -Parent $Destination) ("{0}_{1}.zip" -f (Split-Path -Leaf $Destination), $ts)
            if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
            Compress-Archive -Path (Join-Path $Destination '*') -DestinationPath $zipPath -Force
            Write-Host "Compressed backup to $zipPath"
        }
    }
}

function Invoke-BackupJobs {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$ConfigPath
    )
    if (-not (Test-Path -LiteralPath $ConfigPath)) { throw "Backup config not found: $ConfigPath" }
    $cfg = Get-Content -Raw -LiteralPath $ConfigPath | ConvertFrom-Json
    foreach ($job in $cfg.jobs) {
        Invoke-Backup -Source $job.source -Destination $job.destination -Compress:([bool]$job.compress)
    }
}

Export-ModuleMember -Function Invoke-Backup, Invoke-BackupJobs
