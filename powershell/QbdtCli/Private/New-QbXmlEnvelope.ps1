function New-QbXmlEnvelope {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$InnerXml,

        [string]$Version,

        [ValidateSet('stopOnError', 'continueOnError')]
        [string]$OnError = 'stopOnError'
    )

    $session = Get-QbdtSession -ErrorAction Stop
    if (-not $Version) { $Version = $session.QbxmlVersion }

    @"
<?xml version="1.0" encoding="utf-8"?>
<?qbxml version="$Version"?>
<QBXML>
  <QBXMLMsgsRq onError="$OnError">
$InnerXml
  </QBXMLMsgsRq>
</QBXML>
"@
}

function ConvertTo-QbXmlElement {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [AllowEmptyString()]
        [string]$Value
    )

    if ($null -eq $Value -or $Value -eq '') { return '' }
    $escaped = [System.Security.SecurityElement]::Escape($Value)
    return "      <$Name>$escaped</$Name>"
}
