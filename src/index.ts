#!/usr/bin/env node
import { McpServer } from "@modelcontextprotocol/server";
import { serveStdio } from "@modelcontextprotocol/server/stdio";
import { registerQbdtTools } from "./tools.js";

export function createServer(): McpServer {
  const server = new McpServer({
    name: "qbdt-mcp",
    version: "0.1.0",
  });

  registerQbdtTools(server);
  return server;
}

async function main() {
  await serveStdio(createServer);
  console.error("qbdt-mcp running on stdio");
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
