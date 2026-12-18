function Disconnect-QbDesktop {
    <#
    .SYNOPSIS
        End the QBXML session and release COM objects.
    #>
    [CmdletBinding()]
    param()

    $session = $script:QbSession
    if (-not $session) {
        Write-Verbose "Not connected."
        return
    }

    $rp = $session.RequestProcessor
    $ticket = $session.Ticket

    try {
        Write-QbAudit -Action 'Disconnect-QbDesktop' -Result 'Disconnect' -Data @{}
    }
    catch { }

    try {
        if ($ticket -and $rp) { $rp.EndSession($ticket) }
    }
    catch {
        Write-Warning "EndSession failed: $_"
    }

    try {
        if ($rp) { $rp.CloseConnection() }
    }
    catch {
        Write-Warning "CloseConnection failed: $_"
    }

    try {
        if ($rp) { [System.Runtime.InteropServices.Marshal]::ReleaseComObject($rp) | Out-Null }
    }
    catch { }

    $script:QbSession = $null
    [GC]::Collect()
    [GC]::WaitForPendingFinalizers()
    Write-Host "Disconnected from QuickBooks Desktop." -ForegroundColor Yellow
}
