# Security model

## Defaults

| Gate | Behavior |
|------|----------|
| **ReadOnly** | Default. All write cmdlets throw. |
| **DryRun** | Builds qbXML for writes, audits it, **does not** call `ProcessRequest`. |
| **Write** | Real mutations. Requires `-ConfirmWrite` when `requireConfirmForWrite` is true. |
| **Backup** | Before a confirmed write, copies `.qbw` (+ sidecars) into `backups/` when possible. |
| **Audit** | Every connect/read/write/dry-run/error appends a JSONL line under `logs/`. |

## QuickBooks authorization

1. First connection prompts inside QuickBooks: allow **qbdt-mcp** (or your `appName`).
2. Prefer “Yes, always; allow access even if QuickBooks is not running” only if you understand the risk.
3. Use a dedicated Windows user / QB user with least privilege for automation.

## What this does *not* do

- It does not bypass QuickBooks permissions.
- It does not encrypt the company file.
- File copy backups can fail while QB has the `.qbw` locked — use **File → Back Up** in QB for a guaranteed backup before large imports.
- Do not commit `config/*.local.json`, `logs/`, or `backups/`.

## Company files

- Choose per session: currently open QB file, `-Company` name, or `-CompanyFile` path.
- Optional `companyFile` in a **local** config is opt-in via `-UseConfigCompany` only.

## Recommended workflow for imports

1. `.\qb.ps1 companies` then `.\qb.ps1 backup -Company YourCo` (or QB native backup → `.qbb`)
2. `Connect-QbDesktop -Company YourCo -Mode DryRun` and preview adds
3. Spot-check DryRun XML / audit hashes
4. `Set-QbdtMode -Mode Write` + `-ConfirmWrite` for a **small** batch
5. Verify with `Get-QbCustomer` / `Get-QbInvoice`
6. Scale up
