function Write-QbAudit {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Action,

        [Parameter(Mandatory)]
        [ValidateSet('Read', 'DryRun', 'Write', 'Connect', 'Disconnect', 'Backup', 'Error', 'Info')]
        [string]$Result,

        [hashtable]$Data = @{},

        [string]$RequestXml,

        [string]$ResponseXml
    )

    $session = $script:QbSession
    if (-not $session) { return }

    $entry = [ordered]@{
        timestamp = (Get-Date).ToString('o')
        action    = $Action
        result    = $Result
        mode      = $session.Mode
        appName   = $session.AppName
        company   = $session.CompanyFile
        data      = $Data
    }

    if ($RequestXml) {
        $entry.requestChars = $RequestXml.Length
        $entry.requestSha256 = Get-QbStringHash -Text $RequestXml
        if ($session.AuditIncludeXml) {
            $entry.requestXml = $RequestXml
        }
    }
    if ($ResponseXml) {
        $entry.responseChars = $ResponseXml.Length
        $entry.responseSha256 = Get-QbStringHash -Text $ResponseXml
        if ($session.AuditIncludeXml) {
            $entry.responseXml = $ResponseXml
        }
    }

    $logPath = $session.AuditLogPath
    $dir = Split-Path -Parent $logPath
    if ($dir -and -not (Test-Path $dir)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }

    ($entry | ConvertTo-Json -Compress -Depth 8) | Add-Content -Path $logPath -Encoding UTF8
}

function Get-QbStringHash {
    param([Parameter(Mandatory)][string]$Text)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Text)
        $hash = $sha.ComputeHash($bytes)
        return ([BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
    }
    finally {
        $sha.Dispose()
    }
}
