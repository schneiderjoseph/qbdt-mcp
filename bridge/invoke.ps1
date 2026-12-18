<#
.SYNOPSIS
    JSON bridge for the qbdt-mcp TypeScript MCP server.
    Input:  -RequestJson '{ "action": "...", ... }'
    Output: single JSON object on stdout (errors as { ok:false, error:"..." })
#>
[CmdletBinding()]
param(
    [string]$RequestJson,
    [string]$RequestBase64
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$modulePath = Join-Path $repoRoot 'powershell\QbdtCli\QbdtCli.psd1'

function Write-JsonResult {
    param($Object)
    $Object | ConvertTo-Json -Depth 12 -Compress
}

try {
    if ($RequestBase64) {
        $RequestJson = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($RequestBase64))
    }
    if (-not $RequestJson) {
        throw "Provide -RequestBase64 or -RequestJson"
    }

    Import-Module $modulePath -Force
    $req = $RequestJson | ConvertFrom-Json
    $action = [string]$req.action
    if (-not $action) { throw "Missing action" }

    $company = if ($req.PSObject.Properties.Name -contains 'company' -and $req.company) { [string]$req.company } else { $null }
    $companyFile = if ($req.PSObject.Properties.Name -contains 'companyFile' -and $req.companyFile) { [string]$req.companyFile } else { $null }
    $maxReturned = if ($req.PSObject.Properties.Name -contains 'maxReturned' -and $req.maxReturned) { [int]$req.maxReturned } else { 25 }

    if ($action -eq 'list_companies') {
        $files = @(Get-QbCompanyFile)
        Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; companies = $files })
        return
    }

    $connectParams = @{
        AppName = 'qbdt-mcp'
        Mode    = 'ReadOnly'
    }
    $localConfig = Join-Path $repoRoot 'config\qbdt-mcp.local.json'
    if (Test-Path $localConfig) { $connectParams.ConfigPath = $localConfig }
    if ($companyFile) { $connectParams.CompanyFile = $companyFile }
    elseif ($company) { $connectParams.Company = $company }

    switch ($action) {
        'dry_run_customer' { $connectParams.Mode = 'DryRun' }
        'add_customer' { $connectParams.Mode = 'Write' }
        'dry_run_invoice' { $connectParams.Mode = 'DryRun' }
        'add_invoice' { $connectParams.Mode = 'Write' }
    }

    try {
        Connect-QbDesktop @connectParams | Out-Null

        switch ($action) {
            'status' {
                $session = Get-QbdtSession
                $hostInfo = Get-QbHost
                $co = Get-QbCompany
                Write-JsonResult ([pscustomobject]@{
                        ok      = $true
                        action  = $action
                        session = $session
                        host    = $hostInfo
                        company = $co
                    })
            }
            'get_company' {
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = (Get-QbCompany) })
            }
            'get_host' {
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = (Get-QbHost) })
            }
            'get_customers' {
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = (Get-QbCustomer -MaxReturned $maxReturned) })
            }
            'get_vendors' {
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = (Get-QbVendor -MaxReturned $maxReturned) })
            }
            'get_accounts' {
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = (Get-QbAccount) })
            }
            'get_invoices' {
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = (Get-QbInvoice -MaxReturned $maxReturned) })
            }
            'get_items' {
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = (Get-QbItem -MaxReturned $maxReturned) })
            }
            'backup' {
                $session = Get-QbdtSession
                $path = $companyFile
                if (-not $path -and $company) { $path = Resolve-QbCompanyFile -Company $company }
                if (-not $path -and $session.CompanyFile) { $path = $session.CompanyFile }
                if (-not $path) { throw "backup requires company or companyFile (or an explicit company path in session)." }
                $bak = Backup-QbCompanyFile -Path $path
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = $bak })
            }
            'get_audit_log' {
                $tail = if ($req.PSObject.Properties.Name -contains 'tail') { [int]$req.tail } else { 30 }
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = @(Get-QbAuditLog -Tail $tail) })
            }
            'dry_run_customer' {
                if (-not $req.name) { throw "dry_run_customer requires name" }
                Set-QbdtMode -Mode DryRun
                $email = if ($req.email) { [string]$req.email } else { '' }
                $r = New-QbCustomer -Name ([string]$req.name) -Email $email
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; dryRun = $true; result = $r })
            }
            'add_customer' {
                if (-not $req.name) { throw "add_customer requires name" }
                if (-not $req.confirmWrite) { throw "add_customer requires confirmWrite=true" }
                Set-QbdtMode -Mode Write
                $email = if ($req.email) { [string]$req.email } else { '' }
                $r = New-QbCustomer -Name ([string]$req.name) -Email $email -ConfirmWrite
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; dryRun = $false; result = $r })
            }
            'dry_run_invoice' {
                if (-not $req.customerFullName) { throw "dry_run_invoice requires customerFullName" }
                if (-not $req.lines) { throw "dry_run_invoice requires lines[]" }
                Set-QbdtMode -Mode DryRun
                $lines = @($req.lines | ForEach-Object {
                        $h = @{}
                        $_.PSObject.Properties | ForEach-Object { $h[$_.Name] = $_.Value }
                        $h
                    })
                $r = New-QbInvoice -CustomerFullName ([string]$req.customerFullName) -Line $lines
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; dryRun = $true; result = $r })
            }
            'add_invoice' {
                if (-not $req.customerFullName) { throw "add_invoice requires customerFullName" }
                if (-not $req.lines) { throw "add_invoice requires lines[]" }
                if (-not $req.confirmWrite) { throw "add_invoice requires confirmWrite=true" }
                Set-QbdtMode -Mode Write
                $lines = @($req.lines | ForEach-Object {
                        $h = @{}
                        $_.PSObject.Properties | ForEach-Object { $h[$_.Name] = $_.Value }
                        $h
                    })
                $r = New-QbInvoice -CustomerFullName ([string]$req.customerFullName) -Line $lines -ConfirmWrite
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; dryRun = $false; result = $r })
            }
            'invoke_xml' {
                if (-not $req.requestXml -and -not $req.innerXml) { throw "invoke_xml requires requestXml or innerXml" }
                $isWrite = [bool]$req.isWrite
                if ($isWrite) {
                    if (-not $req.confirmWrite) { throw "write invoke_xml requires confirmWrite=true" }
                    Set-QbdtMode -Mode Write
                    if ($req.requestXml) {
                        $r = Invoke-QbXml -RequestXml ([string]$req.requestXml) -IsWrite -ConfirmWrite -PassThru
                    }
                    else {
                        $r = Invoke-QbXml -InnerXml ([string]$req.innerXml) -IsWrite -ConfirmWrite -PassThru
                    }
                }
                else {
                    if ($req.requestXml) {
                        $r = Invoke-QbXml -RequestXml ([string]$req.requestXml) -PassThru
                    }
                    else {
                        $r = Invoke-QbXml -InnerXml ([string]$req.innerXml) -PassThru
                    }
                }
                Write-JsonResult ([pscustomobject]@{ ok = $true; action = $action; result = $r })
            }
            default { throw "Unknown action: $action" }
        }
    }
    finally {
        try { Disconnect-QbDesktop } catch { }
    }
}
catch {
    Write-JsonResult ([pscustomobject]@{
            ok     = $false
            error  = "$_"
            action = $(if ($action) { $action } else { $null })
        })
    exit 1
}
