function Get-QbCompany {
    <#
    .SYNOPSIS
        CompanyQuery — company metadata.
    #>
    [CmdletBinding()]
    param([switch]$Raw)
    $xml = Invoke-QbXml -InnerXml '    <CompanyQueryRq requestID="1"/>'
    if ($Raw) { return $xml }
    return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName 'CompanyRet'
}

function Get-QbHost {
    <#
    .SYNOPSIS
        HostQuery — QuickBooks product/host info.
    #>
    [CmdletBinding()]
    param([switch]$Raw)
    $xml = Invoke-QbXml -InnerXml '    <HostQueryRq requestID="1"/>'
    if ($Raw) { return $xml }
    return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName 'HostRet'
}

function Get-QbCustomer {
    <#
    .SYNOPSIS
        CustomerQuery with optional MaxReturned / NameFilter.
    #>
    [CmdletBinding()]
    param(
        [int]$MaxReturned = 100,
        [string]$FullName,
        [string]$NameContains,
        [switch]$ActiveOnly,
        [switch]$Raw
    )

    $parts = @("    <CustomerQueryRq requestID=`"1`">")
    if ($MaxReturned -gt 0) { $parts += "      <MaxReturned>$MaxReturned</MaxReturned>" }
    if ($ActiveOnly) { $parts += "      <ActiveStatus>ActiveOnly</ActiveStatus>" }
    if ($FullName) {
        $escaped = [System.Security.SecurityElement]::Escape($FullName)
        $parts += "      <FullName>$escaped</FullName>"
    }
    if ($NameContains) {
        $escaped = [System.Security.SecurityElement]::Escape($NameContains)
        $parts += "      <NameFilter>"
        $parts += "        <MatchCriterion>Contains</MatchCriterion>"
        $parts += "        <Name>$escaped</Name>"
        $parts += "      </NameFilter>"
    }
    $parts += "    </CustomerQueryRq>"

    $xml = Invoke-QbXml -InnerXml ($parts -join "`n")
    if ($Raw) { return $xml }
    return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName 'CustomerRet'
}

function Get-QbVendor {
    [CmdletBinding()]
    param(
        [int]$MaxReturned = 100,
        [string]$FullName,
        [switch]$Raw
    )
    $parts = @("    <VendorQueryRq requestID=`"1`">")
    if ($MaxReturned -gt 0) { $parts += "      <MaxReturned>$MaxReturned</MaxReturned>" }
    if ($FullName) {
        $escaped = [System.Security.SecurityElement]::Escape($FullName)
        $parts += "      <FullName>$escaped</FullName>"
    }
    $parts += "    </VendorQueryRq>"
    $xml = Invoke-QbXml -InnerXml ($parts -join "`n")
    if ($Raw) { return $xml }
    return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName 'VendorRet'
}

function Get-QbAccount {
    [CmdletBinding()]
    param(
        [int]$MaxReturned = 0,
        [switch]$Raw
    )
    $parts = @("    <AccountQueryRq requestID=`"1`">")
    if ($MaxReturned -gt 0) { $parts += "      <MaxReturned>$MaxReturned</MaxReturned>" }
    $parts += "    </AccountQueryRq>"
    $xml = Invoke-QbXml -InnerXml ($parts -join "`n")
    if ($Raw) { return $xml }
    return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName 'AccountRet'
}

function Get-QbInvoice {
    [CmdletBinding()]
    param(
        [int]$MaxReturned = 50,
        [string]$RefNumber,
        [switch]$Raw
    )
    $parts = @("    <InvoiceQueryRq requestID=`"1`">")
    if ($MaxReturned -gt 0) { $parts += "      <MaxReturned>$MaxReturned</MaxReturned>" }
    if ($RefNumber) {
        $escaped = [System.Security.SecurityElement]::Escape($RefNumber)
        $parts += "      <RefNumber>$escaped</RefNumber>"
    }
    $parts += "      <IncludeLineItems>true</IncludeLineItems>"
    $parts += "    </InvoiceQueryRq>"
    $xml = Invoke-QbXml -InnerXml ($parts -join "`n")
    if ($Raw) { return $xml }
    return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName 'InvoiceRet'
}

function Get-QbItem {
    [CmdletBinding()]
    param(
        [int]$MaxReturned = 100,
        [ValidateSet('ItemService', 'ItemNonInventory', 'ItemInventory', 'ItemOtherCharge', 'ItemInventoryAssembly', 'ItemFixedAsset', 'ItemSubtotal', 'ItemDiscount', 'ItemPayment', 'ItemSalesTax', 'ItemSalesTaxGroup', 'ItemGroup', 'All')]
        [string]$Type = 'All',
        [switch]$Raw
    )

    if ($Type -eq 'All') {
        $inner = "    <ItemQueryRq requestID=`"1`">`n"
        if ($MaxReturned -gt 0) { $inner += "      <MaxReturned>$MaxReturned</MaxReturned>`n" }
        $inner += "    </ItemQueryRq>"
        $xml = Invoke-QbXml -InnerXml $inner
        if ($Raw) { return $xml }
        return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName 'ItemServiceRet','ItemNonInventoryRet','ItemInventoryRet','ItemOtherChargeRet','ItemDiscountRet','ItemSalesTaxRet','ItemGroupRet'
    }

    $rq = "${Type}QueryRq"
    $ret = "${Type}Ret"
    $inner = "    <$rq requestID=`"1`">`n"
    if ($MaxReturned -gt 0) { $inner += "      <MaxReturned>$MaxReturned</MaxReturned>`n" }
    $inner += "    </$rq>"
    $xml = Invoke-QbXml -InnerXml $inner
    if ($Raw) { return $xml }
    return ConvertFrom-QbXmlResponse -Xml $xml -IteratorName $ret
}
