/**
 * MCP client smoke: list tools via stdio server.
 */
import { Client } from "@modelcontextprotocol/client";
import { StdioClientTransport } from "@modelcontextprotocol/client/stdio";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");

async function main() {
  const transport = new StdioClientTransport({
    command: "npx",
    args: ["tsx", path.join(root, "src", "index.ts")],
    cwd: root,
  });

  const client = new Client({ name: "qbdt-mcp-smoke", version: "0.1.0" });
  await client.connect(transport);

  const tools = await client.listTools();
  console.log(
    "tools:",
    tools.tools
      .map((t) => t.name)
      .sort()
      .join(", ")
  );

  const listed = await client.callTool({
    name: "qbdt_list_companies",
    arguments: {},
  });
  console.log("qbdt_list_companies:", JSON.stringify(listed, null, 2));

  await client.close();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
