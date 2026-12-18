@{
    RootModule        = 'QbdtCli.psm1'
    ModuleVersion     = '0.1.0'
    GUID              = 'a7c3e9f1-4b2d-4e8a-9c1f-6d5e8a2b3c4d'
    Author            = 'qbdt-mcp'
    CompanyName       = 'Local'
    Copyright         = '(c) 2026. MIT License.'
    Description       = 'Safe read/write client for QuickBooks Desktop via QBXMLRP2 (dry-run, confirm, audit, backup).'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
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
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('QuickBooks', 'QBXML', 'Desktop', 'Accounting')
            LicenseUri = 'https://opensource.org/licenses/MIT'
            ProjectUri = ''
        }
    }
}
