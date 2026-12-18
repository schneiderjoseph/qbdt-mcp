# Lightweight smoke tests (no QuickBooks required)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
Import-Module (Join-Path $repo 'powershell\QbdtCli\QbdtCli.psd1') -Force

Describe 'qbdt-mcp module load' {
    It 'exports Connect-QbDesktop' {
        Get-Command Connect-QbDesktop | Should -Not -BeNullOrEmpty
    }

    It 'loads example config without a fixed company' {
        $cfg = Import-QbdtConfig -Path (Join-Path $repo 'config\qbdt-mcp.example.json')
        $cfg.DefaultMode | Should -Be 'ReadOnly'
        $cfg.RequireConfirmForWrite | Should -Be $true
        $cfg.CompanyFile | Should -BeNullOrEmpty
    }

    It 'refuses session before connect' {
        { Get-QbdtSession } | Should -Throw
    }

    It 'lists company files without connecting' {
        $files = @(Get-QbCompanyFile)
        $files | Should -Not -BeNullOrEmpty
    }
}
