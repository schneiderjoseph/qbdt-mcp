# Agent workflows (qbdt-mcp)

Use these patterns from any MCP agent host.

## Discover

1. `qbdt_list_companies`
2. `qbdt_status` — pass `company` (short name) or omit for the open company
3. `qbdt_get_accounts` / `qbdt_get_customers` / `qbdt_get_items`

## Safe write (customer)

1. `qbdt_backup_company` `{ "company": "Acme" }`
2. `qbdt_dry_run_customer` `{ "company": "Acme", "name": "New Co", "email": "a@b.com" }`
3. Review preview / audit
4. `qbdt_add_customer` `{ "company": "Acme", "name": "New Co", "email": "a@b.com", "confirmWrite": true }`
5. `qbdt_get_customers` to verify

## Safe write (invoice)

1. Confirm customer + item exist (`qbdt_get_customers`, `qbdt_get_items`)
2. `qbdt_dry_run_invoice`
3. `qbdt_add_invoice` with `confirmWrite: true`

## Raw qbXML

`qbdt_invoke_xml` with `innerXml` for custom queries. Mutations need `isWrite: true` and `confirmWrite: true`.

## Agent rules of thumb

- Never invent ListIDs — query first
- Dry-run before every write
- Small batches
- Prefer the company currently open in QuickBooks unless the task names another file
