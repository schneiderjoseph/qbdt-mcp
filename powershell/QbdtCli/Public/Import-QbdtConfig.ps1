function Import-QbdtConfig {
    <#
    .SYNOPSIS
        Load config from JSON. Company file is optional — prefer -Company / currently open QB file.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Config not found: $Path"
    }

    $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8
    $cfg = $raw | ConvertFrom-Json

    $searchPaths = @()
    if (($cfg.PSObject.Properties.Name -contains 'companySearchPaths') -and $cfg.companySearchPaths) {
        $searchPaths = @($cfg.companySearchPaths | ForEach-Object { [string]$_ })
    }

    # Optional last-used hint (local config only)
    $companyFile = $null
    if (($cfg.PSObject.Properties.Name -contains 'companyFile') -and $cfg.companyFile -and [string]$cfg.companyFile -ne '') {
        $companyFile = [string]$cfg.companyFile
    }

    [pscustomobject]@{
        AppName                = if ($cfg.appName) { [string]$cfg.appName } else { 'qbdt-mcp' }
        QbxmlVersion           = if ($cfg.qbxmlVersion) { [string]$cfg.qbxmlVersion } else { '16.0' }
        CompanyFile            = $companyFile
        CompanySearchPaths     = $searchPaths
        ConnectionType         = if ($cfg.connectionType) { [string]$cfg.connectionType } else { 'localQBD' }
        DefaultMode            = if ($cfg.defaultMode) { [string]$cfg.defaultMode } else { 'ReadOnly' }
        AuditLogPath           = if ($cfg.auditLogPath) { [string]$cfg.auditLogPath } else { 'logs\audit.jsonl' }
        BackupDir              = if ($cfg.backupDir) { [string]$cfg.backupDir } else { 'backups' }
        RequireConfirmForWrite = if ($null -ne $cfg.requireConfirmForWrite) { [bool]$cfg.requireConfirmForWrite } else { $true }
        BackupBeforeWrite      = if ($null -ne $cfg.backupBeforeWrite) { [bool]$cfg.backupBeforeWrite } else { $true }
    }
}
