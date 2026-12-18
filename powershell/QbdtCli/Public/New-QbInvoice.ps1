function New-QbInvoice {
    <#
    .SYNOPSIS
        Create a simple invoice (InvoiceAdd) with one or more service/item lines.

    .PARAMETER Line
        Hashtable(s): @{ ItemFullName = 'Hours'; Quantity = 1; Rate = 100; Desc = 'Work' }
        Or @{ AccountFullName = 'Consulting Income'; Amount = 250; Desc = '...' } for expense/account lines where supported.
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        [Parameter(Mandatory)]
        [string]$CustomerFullName,

        [Parameter(Mandatory)]
        [hashtable[]]$Line,

        [string]$TxnDate,
        [string]$RefNumber,
        [string]$Memo,

        [switch]$ConfirmWrite,
        [switch]$SkipBackup,
        [switch]$Raw
    )

    if (-not $TxnDate) {
        $TxnDate = (Get-Date).ToString('yyyy-MM-dd')
    }

    $lines = @(
        '    <InvoiceAddRq requestID="1">',
        '      <InvoiceAdd>',
        '        <CustomerRef>',
        (ConvertTo-QbXmlElement -Name 'FullName' -Value $CustomerFullName),
        '        </CustomerRef>',
        (ConvertTo-QbXmlElement -Name 'TxnDate' -Value $TxnDate),
        (ConvertTo-QbXmlElement -Name 'RefNumber' -Value $RefNumber),
        (ConvertTo-QbXmlElement -Name 'Memo' -Value $Memo)
    )

    foreach ($l in $Line) {
        $lines += '        <InvoiceLineAdd>'
        if ($l.ItemFullName) {
            $lines += '          <ItemRef>'
            $lines += (ConvertTo-QbXmlElement -Name 'FullName' -Value ([string]$l.ItemFullName))
            $lines += '          </ItemRef>'
        }
        if ($l.Desc) { $lines += (ConvertTo-QbXmlElement -Name 'Desc' -Value ([string]$l.Desc)) }
        if ($null -ne $l.Quantity) { $lines += (ConvertTo-QbXmlElement -Name 'Quantity' -Value ([string]$l.Quantity)) }
        if ($null -ne $l.Rate) { $lines += (ConvertTo-QbXmlElement -Name 'Rate' -Value ([string]$l.Rate)) }
        if ($null -ne $l.Amount) { $lines += (ConvertTo-QbXmlElement -Name 'Amount' -Value ([string]$l.Amount)) }
        $lines += '        </InvoiceLineAdd>'
    }

    $lines += '      </InvoiceAdd>'
    $lines += '    </InvoiceAddRq>'
    $inner = ($lines | Where-Object { $_ }) -join "`n"

    if (-not $PSCmdlet.ShouldProcess($CustomerFullName, 'InvoiceAdd')) {
        return
    }

    $result = Invoke-QbXml -InnerXml $inner -IsWrite -ConfirmWrite:$ConfirmWrite -SkipBackup:$SkipBackup -PassThru
    if ($result.DryRun) {
        return $result
    }
    if ($Raw) { return $result.ResponseXml }
    return ConvertFrom-QbXmlResponse -Xml $result.ResponseXml -IteratorName 'InvoiceRet'
}
