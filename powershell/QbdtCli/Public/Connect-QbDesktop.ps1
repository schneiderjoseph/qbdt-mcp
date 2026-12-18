function Connect-QbDesktop {
    <#
    .SYNOPSIS
        Open a QBXMLRP2 session against QuickBooks Desktop.

    .DESCRIPTION
        By default connects to the company currently open in QuickBooks.
        Pass -Company (name) or -CompanyFile (path) to target another file.

    .EXAMPLE
        Connect-QbDesktop                          # currently open company
        Connect-QbDesktop -Company Acme            # resolve by name under search paths
        Connect-QbDesktop -CompanyFile 'D:\Data\Acme.qbw'
    #>
    [CmdletBinding()]
    param(
        [string]$AppName = 'qbdt-mcp',

        # Short name, file name, or 'open'/'current' for the active QB company
        [string]$Company,

        # Full path to a .qbw (wins over -Company)
        [string]$CompanyFile,

        [ValidateSet('localQBD', 'remoteQBD', 'localQBDLaunchUI')]
        [string]$ConnectionType = 'localQBD',

        [ValidateSet('ReadOnly', 'DryRun', 'Write')]
        [string]$Mode = 'ReadOnly',

        [string]$QbxmlVersion = '16.0',

        [string]$AuditLogPath,

        [string]$BackupDir,

        [switch]$AuditIncludeXml,

        [bool]$RequireConfirmForWrite = $true,

        [bool]$BackupBeforeWrite = $true,

        [string]$ConfigPath,

        # Only if set: allow optional companyFile from local config as fallback
        [switch]$UseConfigCompany
    )

    if ($script:QbSession -and $script:QbSession.Ticket) {
        throw "Already connected. Call Disconnect-QbDesktop first (or Switch-QbCompany)."
    }

    $repoRoot = $script:QbModuleRoot
    $cfg = $null
    $searchPaths = $null

    if ($ConfigPath) {
        $cfg = Import-QbdtConfig -Path $ConfigPath
        if (-not $PSBoundParameters.ContainsKey('AppName')) { $AppName = $cfg.AppName }
        if (-not $PSBoundParameters.ContainsKey('ConnectionType')) { $ConnectionType = $cfg.ConnectionType }
        if (-not $PSBoundParameters.ContainsKey('Mode')) { $Mode = $cfg.DefaultMode }
        if (-not $PSBoundParameters.ContainsKey('QbxmlVersion')) { $QbxmlVersion = $cfg.QbxmlVersion }
        if (-not $AuditLogPath) { $AuditLogPath = $cfg.AuditLogPath }
        if (-not $BackupDir) { $BackupDir = $cfg.BackupDir }
        if (-not $PSBoundParameters.ContainsKey('RequireConfirmForWrite')) { $RequireConfirmForWrite = $cfg.RequireConfirmForWrite }
        if (-not $PSBoundParameters.ContainsKey('BackupBeforeWrite')) { $BackupBeforeWrite = $cfg.BackupBeforeWrite }
        if ($cfg.CompanySearchPaths) { $searchPaths = $cfg.CompanySearchPaths }
    }

    # Resolve company: explicit path > -Company name > (optional) config hint > currently open
    $resolved = $null
    if ($CompanyFile) {
        $resolved = Resolve-QbCompanyFile -Company $CompanyFile -SearchPath $searchPaths -ConfigPath $ConfigPath
    }
    elseif ($PSBoundParameters.ContainsKey('Company') -or $Company) {
        $resolved = Resolve-QbCompanyFile -Company $Company -SearchPath $searchPaths -ConfigPath $ConfigPath
    }
    elseif ($UseConfigCompany -and $cfg -and $cfg.CompanyFile) {
        $resolved = Resolve-QbCompanyFile -Company $cfg.CompanyFile -SearchPath $searchPaths -ConfigPath $ConfigPath
    }
    # else $resolved stays $null → BeginSession('') = company already open in QB

    if (-not $AuditLogPath) {
        $AuditLogPath = Join-Path $repoRoot 'logs\audit.jsonl'
    }
    elseif (-not [System.IO.Path]::IsPathRooted($AuditLogPath)) {
        $AuditLogPath = Join-Path $repoRoot $AuditLogPath
    }

    if (-not $BackupDir) {
        $BackupDir = Join-Path $repoRoot 'backups'
    }
    elseif (-not [System.IO.Path]::IsPathRooted($BackupDir)) {
        $BackupDir = Join-Path $repoRoot $BackupDir
    }

    $connTypeMap = @{
        localQBD         = 1
        remoteQBD        = 2
        localQBDLaunchUI = 3
    }

    try {
        $rp = New-Object -ComObject QBXMLRP2.RequestProcessor
    }
    catch {
        throw "Cannot create QBXMLRP2.RequestProcessor. Is QuickBooks Desktop / SDK COM registered? $_"
    }

    $ticket = $null
    try {
        $rp.OpenConnection2('', $AppName, [int]$connTypeMap[$ConnectionType])

        if ($resolved) {
            $ticket = $rp.BeginSession($resolved, 0) # qbFileOpenDoNotCare = 0
        }
        else {
            $ticket = $rp.BeginSession('', 0)
        }

        $script:QbSession = [pscustomobject]@{
            AppName                = $AppName
            CompanyFile            = $resolved
            CompanySelector        = $(if ($CompanyFile) { $CompanyFile } elseif ($Company) { $Company } elseif ($resolved) { $resolved } else { 'current' })
            ConnectionType         = $ConnectionType
            Mode                   = $Mode
            QbxmlVersion           = $QbxmlVersion
            AuditLogPath           = $AuditLogPath
            BackupDir              = $BackupDir
            AuditIncludeXml        = [bool]$AuditIncludeXml
            RequireConfirmForWrite = $RequireConfirmForWrite
            BackupBeforeWrite      = $BackupBeforeWrite
            CompanySearchPaths     = $searchPaths
            ConfigPath             = $ConfigPath
            RequestProcessor       = $rp
            Ticket                 = $ticket
            ConnectedAt            = Get-Date
        }

        Write-QbAudit -Action 'Connect-QbDesktop' -Result 'Connect' -Data @{
            mode           = $Mode
            connectionType = $ConnectionType
            companyFile    = $resolved
            selector       = $script:QbSession.CompanySelector
        }

        $target = if ($resolved) { $resolved } else { '(currently open in QuickBooks)' }
        Write-Host "Connected as '$AppName' → $target (mode=$Mode)." -ForegroundColor Green
        return Get-QbdtSession
    }
    catch {
        if ($ticket -and $rp) {
            try { $rp.EndSession($ticket) } catch { }
        }
        if ($rp) {
            try { $rp.CloseConnection() } catch { }
            try { [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rp) | Out-Null } catch { }
        }
        $script:QbSession = $null
        throw
    }
}

function Switch-QbCompany {
    <#
    .SYNOPSIS
        Disconnect and reconnect to another company file.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Company,

        [ValidateSet('ReadOnly', 'DryRun', 'Write')]
        [string]$Mode,

        [string]$ConfigPath
    )

    $prev = $null
    try { $prev = Get-QbdtSession } catch { }

    $modeToUse = if ($PSBoundParameters.ContainsKey('Mode')) { $Mode } elseif ($prev) { $prev.Mode } else { 'ReadOnly' }
    $cfg = if ($ConfigPath) { $ConfigPath } elseif ($prev -and $prev.ConfigPath) { $prev.ConfigPath } else { $null }
    $app = if ($prev) { $prev.AppName } else { 'qbdt-mcp' }

    if ($script:QbSession) { Disconnect-QbDesktop }

    $params = @{
        AppName = $app
        Company = $Company
        Mode    = $modeToUse
    }
    if ($cfg) { $params.ConfigPath = $cfg }

    Connect-QbDesktop @params
}
