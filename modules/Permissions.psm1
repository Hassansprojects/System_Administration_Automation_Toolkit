
# Permissions.psm1 - NTFS permissions
Set-StrictMode -Version Latest

function Grant-Permission {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Identity,
        [ValidateSet('Full','Modify','Read','Write','ReadExecute')]$Access='Modify'
    )
    if (-not (Test-Path -LiteralPath $Path)) { throw "Path not found: $Path" }
    $map = @{ Full='F'; Modify='M'; Read='R'; Write='W'; ReadExecute='RX' }
    $flag = '(OI)(CI)'
    $perm = $map[$Access]
    $grantSpec = ("{0}:{1}{2}" -f $Identity, $flag, $perm)
    $args = @("`"$Path`"", "/grant", $grantSpec, "/T")
    if ($PSCmdlet.ShouldProcess("$Path","Grant $Access to $Identity")) {
        & icacls @args | Out-Null
        Write-Host "Granted $Access to $Identity on $Path (recursive)."
    }
}

function Get-PermissionsReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$OutCsv = $(Join-Path -Path (Join-Path $PSScriptRoot '..\reports') -ChildPath ("Perms_{0}.csv" -f (Get-Date -Format 'yyyyMMdd_HHmmss')))
    )
    if (-not (Test-Path -LiteralPath $Path)) { throw "Path not found: $Path" }
    $acl = Get-Acl -LiteralPath $Path
    $rows = @()
    foreach ($ace in $acl.Access) {
        $rows += [pscustomobject]@{
            Path = $Path
            Identity = $ace.IdentityReference.ToString()
            Rights   = $ace.FileSystemRights.ToString()
            Type     = $ace.AccessControlType.ToString()
            Inherited= $ace.IsInherited
        }
    }
    $rows | Export-Csv -LiteralPath $OutCsv -NoTypeInformation
    Write-Host "Permissions report saved to $OutCsv"
    return $OutCsv
}

Export-ModuleMember -Function Grant-Permission, Get-PermissionsReport
