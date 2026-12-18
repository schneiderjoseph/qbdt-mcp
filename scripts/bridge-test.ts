/**
 * Direct bridge smoke tests (no MCP transport).
 * Requires QuickBooks Desktop open with a company for most actions.
 */
import { invokeBridge } from "../src/qbBridge.js";

async function run() {
  console.log("=== list_companies ===");
  const companies = await invokeBridge({ action: "list_companies" });
  console.log(JSON.stringify(companies, null, 2));

  const first = (companies.companies as Array<{ Name?: string; Path?: string }> | undefined)?.[0];
  const company = first?.Name;
  console.log(`\nUsing company selector: ${company ?? "(currently open)"}`);

  console.log("\n=== status ===");
  const status = await invokeBridge({
    action: "status",
    ...(company ? { company } : {}),
  });
  console.log(JSON.stringify(status, null, 2));

  console.log("\n=== get_accounts (summary) ===");
  const accounts = await invokeBridge({
    action: "get_accounts",
    ...(company ? { company } : {}),
  });
  const count = (accounts.result as { Count?: number })?.Count;
  console.log(`accounts Count=${count}`);

  console.log("\n=== get_customers ===");
  const customers = await invokeBridge({
    action: "get_customers",
    maxReturned: 10,
    ...(company ? { company } : {}),
  });
  console.log(`customers Count=${(customers.result as { Count?: number })?.Count}`);

  console.log("\n=== dry_run_customer ===");
  const dry = await invokeBridge({
    action: "dry_run_customer",
    name: "MCP DryRun Customer",
    email: "dryrun@example.com",
    ...(company ? { company } : {}),
  });
  console.log(JSON.stringify(dry, null, 2));

  console.log("\nBridge tests OK");
}

run().catch((e) => {
  console.error(e);
  process.exit(1);
});
