<#
.SYNOPSIS
    CLI entrypoint for qbdt-mcp.

.EXAMPLE
    .\qb.ps1 companies
    .\qb.ps1 status
    .\qb.ps1 customers -Company Acme
    .\qb.ps1 company -CompanyFile 'D:\Data\Acme.qbw'
    .\qb.ps1 dry-run-customer -Company Acme -Name "Test"
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet(
        'help', 'companies', 'status', 'company', 'host', 'customers', 'vendors', 'accounts',
        'invoices', 'items', 'backup', 'audit', 'dry-run-customer', 'add-customer'
    )]
    [string]$Command = 'help',

    [string]$Config = '',

    # Company short name, file name, or path — omit to use the company open in QuickBooks
    [string]$Company = '',

    [string]$CompanyFile = '',

    [string]$Name = '',
    [string]$Email = '',
    [int]$MaxReturned = 25,
    [switch]$ConfirmWrite,
    [switch]$IncludeXml,

    # Opt-in: use optional companyFile from local config
    [switch]$UseConfigCompany
)

$ErrorActionPreference = 'Stop'
$repoRoot = $PSScriptRoot
$modulePath = Join-Path $repoRoot 'powershell\QbdtCli\QbdtCli.psd1'

Import-Module $modulePath -Force

function Show-Help {
    @"
qbdt-mcp — safe QuickBooks Desktop CLI

Company selection:
  (default)              company currently open in QuickBooks
  -Company Acme          resolve by name under search paths
  -CompanyFile path.qbw  explicit path
  .\qb.ps1 companies     list .qbw files found locally

Safety:
  ReadOnly (default)  reads only
  DryRun              builds write XML, does NOT send it
  Write               real mutations; requires -ConfirmWrite

Commands:
  .\qb.ps1 companies
  .\qb.ps1 status [-Company Name]
  .\qb.ps1 customers -Company Acme
  .\qb.ps1 accounts -CompanyFile 'D:\QB\Acme.qbw'
  .\qb.ps1 backup -Company Acme
  .\qb.ps1 dry-run-customer -Company Acme -Name "Test"
  .\qb.ps1 add-customer -Company Acme -Name "Test" -ConfirmWrite

Config (optional, no company baked in):
  Copy config\qbdt-mcp.example.json → config\qbdt-mcp.local.json
"@
}

if ($Command -eq 'help') {
    Show-Help
    return
}

$configPath = $null
if ($Config) {
    $configPath = if ([System.IO.Path]::IsPathRooted($Config)) { $Config } else { Join-Path $repoRoot $Config }
}
elseif (Test-Path (Join-Path $repoRoot 'config\qbdt-mcp.local.json')) {
    $configPath = Join-Path $repoRoot 'config\qbdt-mcp.local.json'
}

if ($Command -eq 'companies') {
    $listParams = @{}
    if ($configPath) { $listParams.ConfigPath = $configPath }
    Get-QbCompanyFile @listParams | Format-Table Name, SizeMB, Modified, Path -AutoSize
    return
}

$connectParams = @{
    Mode    = 'ReadOnly'
    AppName = 'qbdt-mcp'
}

if ($configPath) { $connectParams.ConfigPath = $configPath }
if ($CompanyFile) { $connectParams.CompanyFile = $CompanyFile }
elseif ($Company) { $connectParams.Company = $Company }
elseif ($UseConfigCompany) { $connectParams.UseConfigCompany = $true }

if ($IncludeXml) { $connectParams.AuditIncludeXml = $true }

if ($Command -eq 'dry-run-customer') {
    $connectParams.Mode = 'DryRun'
}
elseif ($Command -eq 'add-customer') {
    $connectParams.Mode = 'Write'
}

try {
    Connect-QbDesktop @connectParams | Out-Null

    switch ($Command) {
        'status' {
            Get-QbdtSession | Format-List
            $hostInfo = Get-QbHost
            $co = Get-QbCompany
            [pscustomobject]@{
                Product      = $hostInfo.Items[0].ProductName
                Country      = $hostInfo.Items[0].Country
                Company      = $(if ($co.Items) { $co.Items[0].CompanyName } else { $null })
                CompanyFile  = (Get-QbdtSession).CompanyFile
                Selector     = (Get-QbdtSession).CompanySelector
                Mode         = (Get-QbdtSession).Mode
            }
        }
        'company' { Get-QbCompany | ConvertTo-Json -Depth 6 }
        'host' { Get-QbHost | ConvertTo-Json -Depth 6 }
        'customers' {
            $r = Get-QbCustomer -MaxReturned $MaxReturned
            $r.Items | Select-Object ListID, Name, CompanyName, Email, Balance | Format-Table -AutoSize
            Write-Host "Count: $($r.Count)"
        }
        'vendors' {
            $r = Get-QbVendor -MaxReturned $MaxReturned
            $r.Items | Select-Object ListID, Name, CompanyName, Email, Balance | Format-Table -AutoSize
            Write-Host "Count: $($r.Count)"
        }
        'accounts' {
            $r = Get-QbAccount
            $r.Items | Select-Object ListID, FullName, AccountType, AccountNumber, Balance | Format-Table -AutoSize
            Write-Host "Count: $($r.Count)"
        }
        'invoices' {
            $r = Get-QbInvoice -MaxReturned $MaxReturned
            $r.Items | Select-Object TxnID, RefNumber, TxnDate, CustomerRef, Subtotal, BalanceRemaining | Format-Table -AutoSize
            Write-Host "Count: $($r.Count)"
        }
        'items' {
            $r = Get-QbItem -MaxReturned $MaxReturned
            $r.Items | Select-Object ListID, Name, FullName, IsActive | Format-Table -AutoSize
            Write-Host "Count: $($r.Count)"
        }
        'backup' {
            $session = Get-QbdtSession
            if ($CompanyFile) { Backup-QbCompanyFile -Path $CompanyFile }
            elseif ($session.CompanyFile) { Backup-QbCompanyFile -Path $session.CompanyFile }
            elseif ($Company) {
                $path = Resolve-QbCompanyFile -Company $Company -ConfigPath $configPath
                Backup-QbCompanyFile -Path $path
            }
            else {
                throw "Pass -Company or -CompanyFile for backup when connected to the 'currently open' company without a known path."
            }
        }
        'audit' { Get-QbAuditLog -Tail 30 | ConvertTo-Json -Depth 6 }
        'dry-run-customer' {
            if (-not $Name) { throw "Provide -Name for dry-run-customer" }
            Set-QbdtMode -Mode DryRun
            New-QbCustomer -Name $Name -Email $Email | ConvertTo-Json -Depth 6
        }
        'add-customer' {
            if (-not $Name) { throw "Provide -Name for add-customer" }
            if (-not $ConfirmWrite) { throw "Refusing write without -ConfirmWrite" }
            Set-QbdtMode -Mode Write
            New-QbCustomer -Name $Name -Email $Email -ConfirmWrite | ConvertTo-Json -Depth 6
        }
    }
}
finally {
    if (Get-Module QbdtCli) {
        try { Disconnect-QbDesktop } catch { }
    }
}
