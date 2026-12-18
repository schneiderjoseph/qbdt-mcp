#Requires -Version 5.1

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Module root = .../powershell/QbdtCli → repo root is two levels up
$script:QbModuleRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$script:QbSession = $null

$private = Get-ChildItem -Path (Join-Path $PSScriptRoot 'Private') -Filter '*.ps1' -ErrorAction SilentlyContinue
$public  = Get-ChildItem -Path (Join-Path $PSScriptRoot 'Public')  -Filter '*.ps1' -ErrorAction SilentlyContinue

foreach ($file in @($private + $public)) {
    . $file.FullName
}

Export-ModuleMember -Function @(
    'Connect-QbDesktop'
    'Disconnect-QbDesktop'
    'Switch-QbCompany'
    'Invoke-QbXml'
    'Get-QbCompany'
    'Get-QbHost'
    'Get-QbCustomer'
    'Get-QbVendor'
    'Get-QbAccount'
    'Get-QbInvoice'
    'Get-QbItem'
    'Get-QbCompanyFile'
    'Resolve-QbCompanyFile'
    'New-QbCustomer'
    'New-QbInvoice'
    'Backup-QbCompanyFile'
    'Get-QbAuditLog'
    'Import-QbdtConfig'
    'Set-QbdtMode'
    'Get-QbdtSession'
)

# Ensure COM session is cleaned up if the module is removed
$ExecutionContext.SessionState.Module.OnRemove = {
    if ($script:QbSession) {
        try { Disconnect-QbDesktop } catch { }
    }
}
