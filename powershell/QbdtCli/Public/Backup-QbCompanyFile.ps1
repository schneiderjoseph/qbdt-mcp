function Backup-QbCompanyFile {
    <#
    .SYNOPSIS
        Copy the .qbw (and common sidecars) to the backup folder before writes.

    .NOTES
        Best done with QuickBooks closed for a cold copy. If QB has the file locked,
        copy may fail — close QB or use File > Backup inside QuickBooks.
    #>
    [CmdletBinding()]
    param(
        [string]$Path,

        [string]$DestinationDir
    )

    $session = $null
    try { $session = Get-QbdtSession } catch { }

    if (-not $Path) {
        if ($session -and $session.CompanyFile) {
            $Path = $session.CompanyFile
        }
        else {
            throw "Provide -Path to the .qbw company file."
        }
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Company file not found: $Path"
    }

    if (-not $DestinationDir) {
        if ($session -and $session.BackupDir) {
            $DestinationDir = $session.BackupDir
        }
        else {
            $DestinationDir = Join-Path $script:QbModuleRoot 'backups'
        }
    }

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $name = [System.IO.Path]::GetFileNameWithoutExtension($Path)
    $dest = Join-Path $DestinationDir "$name-$stamp"
    New-Item -ItemType Directory -Force -Path $dest | Out-Null

    $targets = [System.Collections.Generic.List[string]]::new()
    $targets.Add($Path) | Out-Null

    foreach ($sib in @(
            "$Path.ND",
            "$Path.TLG",
            "$Path.DSN",
            ([System.IO.Path]::ChangeExtension($Path, 'ND')),
            ([System.IO.Path]::ChangeExtension($Path, 'TLG')),
            ([System.IO.Path]::ChangeExtension($Path, 'DSN'))
        )) {
        if ((Test-Path -LiteralPath $sib) -and -not $targets.Contains($sib)) {
            $targets.Add($sib) | Out-Null
        }
    }

    $copied = @()
    $failed = @()

    foreach ($file in $targets) {
        try {
            $leaf = Split-Path -Leaf $file
            Copy-Item -LiteralPath $file -Destination (Join-Path $dest $leaf) -Force -ErrorAction Stop
            $copied += $leaf
        }
        catch {
            $failed += [pscustomobject]@{ File = $file; Error = "$_" }
        }
    }

    $result = [pscustomobject]@{
        Destination = $dest
        Copied      = $copied
        Failed      = $failed
        At          = Get-Date
    }

    if ($session) {
        Write-QbAudit -Action 'Backup-QbCompanyFile' -Result 'Backup' -Data @{
            destination = $dest
            copied      = $copied
            failedCount = @($failed).Count
        }
    }

    if ($failed.Count -gt 0) {
        Write-Warning "Some files could not be copied (often because QuickBooks has them locked). Prefer File > Backup in QB, or close QB for a cold copy."
        $failed | ForEach-Object { Write-Warning ("  {0}: {1}" -f $_.File, $_.Error) }
    }
    else {
        Write-Host "Backup OK -> $dest" -ForegroundColor Green
    }

    return $result
}
