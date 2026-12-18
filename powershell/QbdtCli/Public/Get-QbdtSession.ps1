function Get-QbdtSession {
    <#
    .SYNOPSIS
        Return the current session (without exposing the raw ticket unless needed).
    #>
    [CmdletBinding()]
    param(
        [switch]$IncludeTicket
    )

    if (-not $script:QbSession) {
        throw "Not connected. Call Connect-QbDesktop first."
    }

    $s = $script:QbSession
    $view = [ordered]@{
        AppName                = $s.AppName
        CompanyFile            = $s.CompanyFile
        CompanySelector        = $s.CompanySelector
        ConnectionType         = $s.ConnectionType
        Mode                   = $s.Mode
        QbxmlVersion           = $s.QbxmlVersion
        AuditLogPath           = $s.AuditLogPath
        BackupDir              = $s.BackupDir
        RequireConfirmForWrite = $s.RequireConfirmForWrite
        BackupBeforeWrite      = $s.BackupBeforeWrite
        ConfigPath             = $s.ConfigPath
        ConnectedAt            = $s.ConnectedAt
        HasTicket              = [bool]$s.Ticket
    }

    if ($IncludeTicket) {
        $view.Ticket = $s.Ticket
    }

    [pscustomobject]$view
}
