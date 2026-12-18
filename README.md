# qbdt-mcp

MCP server for **QuickBooks Desktop** (qbXML / `QBXMLRP2`). Exposes safe read/write tools for **AI agents**.

Safety rails: ReadOnly by default, DryRun previews, `confirmWrite` for real mutations, backup + audit log.

## Requirements

- Windows + QuickBooks Desktop
- Node.js 20+
- PowerShell 5.1+
- QuickBooks open with a company file; authorize app **qbdt-mcp** on first connect

## Install

```powershell
npm install
npm run build
```

## Agent MCP config

Point any MCP-capable agent host at this server (stdio):

```json
{
  "mcpServers": {
    "qbdt-mcp": {
      "command": "npx",
      "args": ["tsx", "C:/absolute/path/to/qbdt-mcp/src/index.ts"]
    }
  }
}
```

After `npm run build`, you can use `node` + `dist/index.js` instead of `tsx`.

See `examples/mcp-config.example.json` and `examples/agent-workflows.md`.

## MCP tools

| Tool | Kind |
|------|------|
| `qbdt_list_companies` | read |
| `qbdt_status` | read |
| `qbdt_get_company` / `_customers` / `_vendors` / `_accounts` / `_invoices` / `_items` | read |
| `qbdt_backup_company` | backup |
| `qbdt_get_audit_log` | read |
| `qbdt_dry_run_customer` / `qbdt_dry_run_invoice` | dry-run |
| `qbdt_add_customer` / `qbdt_add_invoice` | write (`confirmWrite: true`) |
| `qbdt_invoke_xml` | raw qbXML |

Writes require `confirmWrite: true`. Prefer dry-run + backup first.

## Company selection

| How | Example |
|-----|---------|
| Currently open in QB | omit `company` |
| By name | `"company": "Acme"` |
| By path | `"companyFile": "D:\\QB\\Acme.qbw"` |
| List `.qbw` | `qbdt_list_companies` |

## CLI

```powershell
.\qbdt.ps1 companies
.\qbdt.ps1 status
.\qbdt.ps1 customers -Company Acme
```

## Dev / test

```powershell
npm run bridge:test   # needs QuickBooks open
npm run smoke         # lists MCP tools + list_companies
```

## Layout

```
src/                 TypeScript MCP server (for agents)
bridge/invoke.ps1    JSON bridge → PowerShell
powershell/QbdtCli/  QBXML session + safety
examples/            agent workflows + MCP config sample
qbdt.ps1             CLI
```

## License

MIT
