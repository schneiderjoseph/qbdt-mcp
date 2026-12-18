function ConvertFrom-QbXmlResponse {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Xml,

        [Parameter(Mandatory)]
        [string[]]$IteratorName
    )

    $doc = New-Object System.Xml.XmlDocument
    $doc.PreserveWhitespace = $false
    try {
        $doc.LoadXml($Xml)
    }
    catch {
        throw "Invalid QBXML response: $_"
    }

    $results = @()
    foreach ($name in $IteratorName) {
        $nodes = $doc.SelectNodes("//$name")
        if (-not $nodes) { continue }
        foreach ($node in $nodes) {
            $results += ConvertFrom-QbXmlNode -Node $node
        }
    }

    # Surface status on the request wrappers
    $statuses = @()
    foreach ($n in $doc.SelectNodes('//*[@statusCode]')) {
        $statuses += [pscustomobject]@{
            Element    = $n.LocalName
            StatusCode = $n.GetAttribute('statusCode')
            StatusSeverity = $n.GetAttribute('statusSeverity')
            StatusMessage  = $n.GetAttribute('statusMessage')
        }
    }

    [pscustomobject]@{
        Items    = $results
        Statuses = $statuses
        Count    = $results.Count
    }
}

function ConvertFrom-QbXmlNode {
    param(
        [Parameter(Mandatory)]
        [System.Xml.XmlNode]$Node
    )

    $obj = [ordered]@{}
    foreach ($child in $Node.ChildNodes) {
        if ($child.NodeType -ne [System.Xml.XmlNodeType]::Element) { continue }

        if ($child.HasChildNodes -and ($child.ChildNodes | Where-Object { $_.NodeType -eq 'Element' })) {
            # Nested aggregate (e.g. CustomerRef, InvoiceLineRet)
            if ($child.LocalName -match 'Ret$' -or ($child.SelectNodes('./*').Count -gt 1)) {
                $siblings = @($Node.SelectNodes("./$($child.LocalName)"))
                if ($siblings.Count -gt 1) {
                    if (-not $obj.Contains($child.LocalName)) {
                        $obj[$child.LocalName] = @()
                    }
                    # only add once per unique walk — handled by collecting all later
                }
            }
            $obj[$child.LocalName] = ConvertFrom-QbXmlNode -Node $child
        }
        else {
            $obj[$child.LocalName] = $child.InnerText
        }
    }

    # Collect repeated line items properly
    $lineNames = @('InvoiceLineRet', 'InvoiceLineGroupRet', 'DataExtRet')
    foreach ($ln in $lineNames) {
        $lines = @($Node.SelectNodes("./$ln"))
        if ($lines.Count -gt 0) {
            $obj[$ln] = @($lines | ForEach-Object { ConvertFrom-QbXmlNode -Node $_ })
        }
    }

    [pscustomobject]$obj
}
