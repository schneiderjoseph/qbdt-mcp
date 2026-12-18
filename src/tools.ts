import type { McpServer } from "@modelcontextprotocol/server";
import * as z from "zod/v4";
import { invokeBridge, textResult, toolError } from "./qbBridge.js";

const companySelect = {
  company: z
    .string()
    .optional()
    .describe("Company short name (e.g. Acme), .qbw file name, or omit for currently open company"),
  companyFile: z
    .string()
    .optional()
    .describe("Full path to a .qbw file (wins over company)"),
};

export function registerQbdtTools(server: McpServer): void {
  server.registerTool(
    "qbdt_list_companies",
    {
      title: "List company files",
      description:
        "List QuickBooks Desktop .qbw company files found under configured search paths. Does not require QuickBooks to be open.",
      inputSchema: z.object({}),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async () => {
      try {
        const r = await invokeBridge({ action: "list_companies" });
        return textResult(r);
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_status",
    {
      title: "QB Desktop status",
      description:
        "Connect and return host + company metadata for the selected (or currently open) company.",
      inputSchema: z.object(companySelect),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "status", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_get_company",
    {
      title: "CompanyQuery",
      description: "QuickBooks CompanyQuery — company info.",
      inputSchema: z.object(companySelect),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "get_company", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_get_customers",
    {
      title: "CustomerQuery",
      description: "List customers (paginated via maxReturned).",
      inputSchema: z.object({
        ...companySelect,
        maxReturned: z.number().int().min(1).max(500).optional().describe("Default 25"),
      }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "get_customers", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_get_vendors",
    {
      title: "VendorQuery",
      description: "List vendors.",
      inputSchema: z.object({
        ...companySelect,
        maxReturned: z.number().int().min(1).max(500).optional(),
      }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "get_vendors", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_get_accounts",
    {
      title: "AccountQuery",
      description: "List chart of accounts.",
      inputSchema: z.object(companySelect),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "get_accounts", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_get_invoices",
    {
      title: "InvoiceQuery",
      description: "List invoices (includes line items).",
      inputSchema: z.object({
        ...companySelect,
        maxReturned: z.number().int().min(1).max(200).optional(),
      }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "get_invoices", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_get_items",
    {
      title: "ItemQuery",
      description: "List items (services, inventory, etc.).",
      inputSchema: z.object({
        ...companySelect,
        maxReturned: z.number().int().min(1).max(500).optional(),
      }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "get_items", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_backup_company",
    {
      title: "Backup company file",
      description:
        "Copy .qbw (+ sidecars) into backups/. Prefer closing QuickBooks for a cold copy, or use File > Backup in QB.",
      inputSchema: z.object(companySelect),
      annotations: { readOnlyHint: false, destructiveHint: false, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "backup", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_get_audit_log",
    {
      title: "Read audit log",
      description: "Read recent qbdt-mcp JSONL audit entries.",
      inputSchema: z.object({
        tail: z.number().int().min(1).max(500).optional().describe("Default 30"),
      }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "get_audit_log", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_dry_run_customer",
    {
      title: "Dry-run CustomerAdd",
      description:
        "Build a CustomerAdd request and audit it WITHOUT sending to QuickBooks. Always prefer this before qbdt_add_customer.",
      inputSchema: z.object({
        ...companySelect,
        name: z.string().min(1).describe("Customer Name (unique in QB)"),
        email: z.string().optional(),
      }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "dry_run_customer", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_add_customer",
    {
      title: "CustomerAdd (write)",
      description:
        "Create a customer in QuickBooks Desktop. REQUIRES confirmWrite=true. Prefer qbdt_dry_run_customer and qbdt_backup_company first.",
      inputSchema: z.object({
        ...companySelect,
        name: z.string().min(1),
        email: z.string().optional(),
        confirmWrite: z
          .boolean()
          .describe("Must be true to perform a real write"),
      }),
      annotations: { readOnlyHint: false, destructiveHint: false, openWorldHint: false },
    },
    async (args) => {
      try {
        if (!args.confirmWrite) {
          return toolError(
            new Error("Refusing write: set confirmWrite=true after dry-run review.")
          );
        }
        return textResult(await invokeBridge({ action: "add_customer", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_dry_run_invoice",
    {
      title: "Dry-run InvoiceAdd",
      description: "Preview InvoiceAdd XML without sending it to QuickBooks.",
      inputSchema: z.object({
        ...companySelect,
        customerFullName: z.string().min(1),
        lines: z
          .array(
            z.object({
              ItemFullName: z.string().optional(),
              Desc: z.string().optional(),
              Quantity: z.union([z.string(), z.number()]).optional(),
              Rate: z.union([z.string(), z.number()]).optional(),
              Amount: z.union([z.string(), z.number()]).optional(),
            })
          )
          .min(1),
      }),
      annotations: { readOnlyHint: true, openWorldHint: false },
    },
    async (args) => {
      try {
        return textResult(await invokeBridge({ action: "dry_run_invoice", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_add_invoice",
    {
      title: "InvoiceAdd (write)",
      description:
        "Create an invoice. REQUIRES confirmWrite=true. Prefer dry-run + backup first.",
      inputSchema: z.object({
        ...companySelect,
        customerFullName: z.string().min(1),
        lines: z
          .array(
            z.object({
              ItemFullName: z.string().optional(),
              Desc: z.string().optional(),
              Quantity: z.union([z.string(), z.number()]).optional(),
              Rate: z.union([z.string(), z.number()]).optional(),
              Amount: z.union([z.string(), z.number()]).optional(),
            })
          )
          .min(1),
        confirmWrite: z.boolean(),
      }),
      annotations: { readOnlyHint: false, destructiveHint: false, openWorldHint: false },
    },
    async (args) => {
      try {
        if (!args.confirmWrite) {
          return toolError(
            new Error("Refusing write: set confirmWrite=true after dry-run review.")
          );
        }
        return textResult(await invokeBridge({ action: "add_invoice", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );

  server.registerTool(
    "qbdt_invoke_xml",
    {
      title: "Raw qbXML",
      description:
        "Send raw qbXML (full requestXml or innerXml fragment). Writes require isWrite=true and confirmWrite=true.",
      inputSchema: z.object({
        ...companySelect,
        requestXml: z.string().optional().describe("Full QBXML document"),
        innerXml: z.string().optional().describe("Inner request nodes only"),
        isWrite: z.boolean().optional().describe("Mark as mutating request"),
        confirmWrite: z.boolean().optional(),
      }),
      annotations: { readOnlyHint: false, openWorldHint: false },
    },
    async (args) => {
      try {
        if (args.isWrite && !args.confirmWrite) {
          return toolError(
            new Error("Write invoke_xml requires confirmWrite=true")
          );
        }
        return textResult(await invokeBridge({ action: "invoke_xml", ...args }));
      } catch (e) {
        return toolError(e);
      }
    }
  );
}
