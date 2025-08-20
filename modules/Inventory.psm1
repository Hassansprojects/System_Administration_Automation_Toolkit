
# Inventory.psm1 - system audit
Set-StrictMode -Version Latest

function Get-SystemInventory {
    [CmdletBinding()]
    param(
        [string]$OutJson = $(Join-Path -Path (Join-Path $PSScriptRoot '..\reports') -ChildPath ("Inventory_{0}_{1}.json" -f $env:COMPUTERNAME, (Get-Date -Format 'yyyyMMdd_HHmmss')))
    )
    $os = Get-CimInstance Win32_OperatingSystem
    $cs = Get-CimInstance Win32_ComputerSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $memGB = [math]::Round($cs.TotalPhysicalMemory/1GB,2)
    $disks = Get-Volume | Select-Object DriveLetter,FileSystemLabel,FileSystem,Size,SizeRemaining
    $net = Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -notlike '169.254*'} | Select-Object InterfaceAlias,IPAddress
    $hotfix = Get-HotFix | Select-Object -First 10 HotFixID,InstalledOn
    $services = Get-Service | Where-Object {$_.Status -eq 'Running'} | Select-Object -First 20 Name,DisplayName,Status

    $apps = @()
    $paths = @(
        'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($p in $paths) {
        try {
            $items = Get-ItemProperty $p -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName } |
                Select-Object -First 30 DisplayName, DisplayVersion, Publisher
            $apps += $items
        } catch {}
    }

    $obj = [pscustomobject]@{
        Timestamp = (Get-Date).ToString('s')
        ComputerName = $env:COMPUTERNAME
        UserName = $env:USERNAME
        OS = "$($os.Caption) ($($os.OSArchitecture))"
        BuildNumber = $os.BuildNumber
        CPU = $cpu.Name
        MemoryGB = $memGB
        Disks = $disks
        Network = $net
        RecentHotfixes = $hotfix
        RunningServicesSample = $services
        InstalledAppsSample = $apps
    }
    $json = $obj | ConvertTo-Json -Depth 6
    $dir = Split-Path -Parent $OutJson
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
    $json | Out-File -LiteralPath $OutJson -Encoding utf8
    Write-Host "Inventory written to $OutJson"
    return $OutJson
}

Export-ModuleMember -Function Get-SystemInventory
