function Assert-QbMode {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [ValidateSet('Read', 'Write')]
        [string]$Operation,

        [switch]$ConfirmWrite
    )

    $session = Get-QbdtSession -ErrorAction Stop

    if ($Operation -eq 'Read') {
        return
    }

    switch ($session.Mode) {
        'ReadOnly' {
            throw "Mode is ReadOnly. Refusing write. Use Set-QbdtMode -Mode DryRun|Write and pass -ConfirmWrite."
        }
        'DryRun' {
            return 'DryRun'
        }
        'Write' {
            if ($session.RequireConfirmForWrite -and -not $ConfirmWrite) {
                throw "Write mode requires -ConfirmWrite. Re-run with -ConfirmWrite after reviewing the request."
            }
            return 'Write'
        }
        default {
            throw "Unknown mode: $($session.Mode)"
        }
    }
}
