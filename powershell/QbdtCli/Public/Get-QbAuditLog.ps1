function Get-QbAuditLog {
    <#
    .SYNOPSIS
        Read recent audit log entries (JSONL).
    #>
    [CmdletBinding()]
    param(
        [int]$Tail = 50,
        [string]$Path
    )

    if (-not $Path) {
        try {
            $Path = (Get-QbdtSession).AuditLogPath
        }
        catch {
            $Path = Join-Path $script:QbModuleRoot 'logs\audit.jsonl'
        }
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Warning "No audit log at $Path"
        return @()
    }

    Get-Content -LiteralPath $Path -Tail $Tail -Encoding UTF8 |
        ForEach-Object {
            try { $_ | ConvertFrom-Json } catch { [pscustomobject]@{ raw = $_; parseError = "$_" } }
        }
}
