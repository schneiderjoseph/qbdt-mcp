function Get-QbCompanyFile {
    <#
    .SYNOPSIS
        List .qbw company files found under search paths.

    .EXAMPLE
        Get-QbCompanyFile
        Get-QbCompanyFile -SearchPath 'D:\QB Data'
    #>
    [CmdletBinding()]
    param(
        [string[]]$SearchPath,

        [string]$ConfigPath
    )

    $paths = [System.Collections.Generic.List[string]]::new()

    if ($SearchPath) {
        foreach ($p in $SearchPath) { $paths.Add((Expand-QbPath $p)) | Out-Null }
    }
    else {
        $cfgPaths = @()
        if ($ConfigPath -and (Test-Path -LiteralPath $ConfigPath)) {
            $cfg = Import-QbdtConfig -Path $ConfigPath
            if ($cfg.CompanySearchPaths) { $cfgPaths = @($cfg.CompanySearchPaths) }
        }

        if ($cfgPaths.Count -gt 0) {
            foreach ($p in $cfgPaths) { $paths.Add((Expand-QbPath $p)) | Out-Null }
        }
        else {
            foreach ($p in @(
                    'C:\Users\Public\Documents\Intuit\QuickBooks\Company Files',
                    (Join-Path $env:USERPROFILE 'Documents\Intuit\QuickBooks\Company Files')
                )) {
                $paths.Add($p) | Out-Null
            }
        }
    }

    $seen = @{}
    $results = @()
    foreach ($dir in $paths) {
        if (-not $dir -or -not (Test-Path -LiteralPath $dir)) { continue }
        Get-ChildItem -LiteralPath $dir -Filter '*.qbw' -File -ErrorAction SilentlyContinue |
            ForEach-Object {
                if ($seen.ContainsKey($_.FullName)) { return }
                $seen[$_.FullName] = $true
                $results += [pscustomobject]@{
                    Name     = $_.BaseName
                    FileName = $_.Name
                    Path     = $_.FullName
                    SizeMB   = [math]::Round($_.Length / 1MB, 2)
                    Modified = $_.LastWriteTime
                }
            }
    }

    $results | Sort-Object Name
}

function Resolve-QbCompanyFile {
    <#
    .SYNOPSIS
        Resolve a company selector to a full .qbw path, or $null for "currently open in QuickBooks".

    .PARAMETER Company
        Full path to a .qbw, a file name (Acme.qbw), or a short name (Acme).
        Empty / 'open' / 'current' → use the company already open in QuickBooks.
    #>
    [CmdletBinding()]
    param(
        [string]$Company,

        [string[]]$SearchPath,

        [string]$ConfigPath
    )

    if (-not $Company -or $Company -match '^(open|current|active)$') {
        return $null
    }

    $expanded = Expand-QbPath $Company

    if ($expanded -match '\.qbw$' -and (Test-Path -LiteralPath $expanded)) {
        return (Resolve-Path -LiteralPath $expanded).Path
    }

    if (Test-Path -LiteralPath $expanded -PathType Leaf) {
        return (Resolve-Path -LiteralPath $expanded).Path
    }

    $listParams = @{}
    if ($SearchPath) { $listParams.SearchPath = $SearchPath }
    if ($ConfigPath) { $listParams.ConfigPath = $ConfigPath }
    $matches = @(Get-QbCompanyFile @listParams | Where-Object {
            $_.Name -eq $Company -or
            $_.FileName -eq $Company -or
            $_.Name -like $Company -or
            $_.Path -eq $expanded
        })

    if ($matches.Count -eq 1) {
        return $matches[0].Path
    }
    if ($matches.Count -gt 1) {
        $names = ($matches | ForEach-Object { $_.Path }) -join "`n  "
        throw "Ambiguous company '$Company'. Matches:`n  $names`nPass a full -CompanyFile path."
    }

    throw "Company not found: '$Company'. Run Get-QbCompanyFile (or .\qb.ps1 companies) to list options, or pass a full .qbw path."
}

function Expand-QbPath {
    param([string]$Path)
    if (-not $Path) { return $Path }
    return [Environment]::ExpandEnvironmentVariables($Path)
}
