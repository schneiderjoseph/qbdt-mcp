function Invoke-QbXml {
    <#
    .SYNOPSIS
        Send a raw qbXML request. Writes are blocked unless mode allows it.

    .PARAMETER IsWrite
        Mark the request as a mutating operation (Add/Mod/Del). Enforces safety gates.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, ParameterSetName = 'Raw')]
        [string]$RequestXml,

        [Parameter(Mandatory, ParameterSetName = 'Inner')]
        [string]$InnerXml,

        [Parameter(ParameterSetName = 'Inner')]
        [ValidateSet('stopOnError', 'continueOnError')]
        [string]$OnError = 'stopOnError',

        [switch]$IsWrite,

        [switch]$ConfirmWrite,

        [switch]$SkipBackup,

        [switch]$PassThru
    )

    $session = $script:QbSession
    if (-not $session -or -not $session.Ticket) {
        throw "Not connected. Call Connect-QbDesktop first."
    }

    if ($PSCmdlet.ParameterSetName -eq 'Inner') {
        $RequestXml = New-QbXmlEnvelope -InnerXml $InnerXml -OnError $OnError
    }

    $effective = 'Read'
    if ($IsWrite) {
        $gate = Assert-QbMode -Operation Write -ConfirmWrite:$ConfirmWrite
        if ($gate -eq 'DryRun') {
            Write-QbAudit -Action 'Invoke-QbXml' -Result 'DryRun' -RequestXml $RequestXml -Data @{
                skipped = $true
                reason  = 'DryRun mode — request not sent to QuickBooks'
            }
            Write-Host "[DryRun] Write request NOT sent ($($RequestXml.Length) chars)." -ForegroundColor Magenta
            if ($PassThru) {
                return [pscustomobject]@{
                    DryRun     = $true
                    RequestXml = $RequestXml
                    ResponseXml = $null
                }
            }
            return $RequestXml
        }
        $effective = 'Write'

        if ($session.BackupBeforeWrite -and -not $SkipBackup) {
            if ($session.CompanyFile -and (Test-Path -LiteralPath $session.CompanyFile)) {
                Backup-QbCompanyFile -Path $session.CompanyFile | Out-Null
            }
            else {
                Write-Warning "BackupBeforeWrite is on but CompanyFile is missing/unreadable. Continuing after your -ConfirmWrite."
            }
        }
    }

    try {
        $response = $session.RequestProcessor.ProcessRequest($session.Ticket, $RequestXml)
        Write-QbAudit -Action 'Invoke-QbXml' -Result $effective -RequestXml $RequestXml -ResponseXml $response -Data @{
            isWrite = [bool]$IsWrite
        }

        if ($response -match 'statusCode="(?!0")\d+"') {
            Write-Warning "QB response contains non-zero statusCode(s). Inspect ResponseXml."
        }

        if ($PassThru) {
            return [pscustomobject]@{
                DryRun      = $false
                RequestXml  = $RequestXml
                ResponseXml = $response
            }
        }
        return $response
    }
    catch {
        Write-QbAudit -Action 'Invoke-QbXml' -Result 'Error' -RequestXml $RequestXml -Data @{
            error = "$_"
        }
        throw
    }
}
