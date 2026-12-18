function Set-QbdtMode {
    <#
    .SYNOPSIS
        Switch safety mode: ReadOnly (default), DryRun (simulate writes), Write (real mutations).
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('ReadOnly', 'DryRun', 'Write')]
        [string]$Mode
    )

    $session = Get-QbdtSession -ErrorAction Stop
    $prev = $script:QbSession.Mode
    $script:QbSession.Mode = $Mode

    Write-QbAudit -Action 'Set-QbdtMode' -Result 'Info' -Data @{
        from = $prev
        to   = $Mode
    }

    Write-Host "Mode: $prev -> $Mode" -ForegroundColor Cyan
    if ($Mode -eq 'Write') {
        Write-Warning "WRITE MODE ENABLED. Mutations require -ConfirmWrite. Prefer Backup-QbCompanyFile first."
    }
}
