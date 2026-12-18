function New-QbCustomer {
    <#
    .SYNOPSIS
        Create a customer (CustomerAdd). Blocked in ReadOnly; DryRun previews XML; Write needs -ConfirmWrite.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [string]$CompanyName,
        [string]$FirstName,
        [string]$LastName,
        [string]$Email,
        [string]$Phone,
        [string]$BillAddress1,
        [string]$BillCity,
        [string]$BillState,
        [string]$BillPostalCode,
        [string]$BillCountry,

        [switch]$ConfirmWrite,
        [switch]$SkipBackup,
        [switch]$Raw
    )

    $lines = @(
        '    <CustomerAddRq requestID="1">',
        '      <CustomerAdd>',
        (ConvertTo-QbXmlElement -Name 'Name' -Value $Name),
        (ConvertTo-QbXmlElement -Name 'CompanyName' -Value $CompanyName),
        (ConvertTo-QbXmlElement -Name 'FirstName' -Value $FirstName),
        (ConvertTo-QbXmlElement -Name 'LastName' -Value $LastName),
        (ConvertTo-QbXmlElement -Name 'Email' -Value $Email),
        (ConvertTo-QbXmlElement -Name 'Phone' -Value $Phone)
    )

    $addrParts = @(
        (ConvertTo-QbXmlElement -Name 'Addr1' -Value $BillAddress1),
        (ConvertTo-QbXmlElement -Name 'City' -Value $BillCity),
        (ConvertTo-QbXmlElement -Name 'State' -Value $BillState),
        (ConvertTo-QbXmlElement -Name 'PostalCode' -Value $BillPostalCode),
        (ConvertTo-QbXmlElement -Name 'Country' -Value $BillCountry)
    ) | Where-Object { $_ }

    if ($addrParts.Count -gt 0) {
        $lines += '        <BillAddress>'
        $lines += $addrParts
        $lines += '        </BillAddress>'
    }

    $lines += '      </CustomerAdd>'
    $lines += '    </CustomerAddRq>'
    $inner = ($lines | Where-Object { $_ }) -join "`n"

    if (-not $PSCmdlet.ShouldProcess($Name, 'CustomerAdd')) {
        return
    }

    $result = Invoke-QbXml -InnerXml $inner -IsWrite -ConfirmWrite:$ConfirmWrite -SkipBackup:$SkipBackup -PassThru
    if ($result.DryRun) {
        return $result
    }
    if ($Raw) { return $result.ResponseXml }
    return ConvertFrom-QbXmlResponse -Xml $result.ResponseXml -IteratorName 'CustomerRet'
}
