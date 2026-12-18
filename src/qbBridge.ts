import { spawn } from "node:child_process";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
export const REPO_ROOT = path.resolve(__dirname, "..");
const BRIDGE = path.join(REPO_ROOT, "bridge", "invoke.ps1");

export type BridgeRequest = {
  action: string;
  company?: string;
  companyFile?: string;
  maxReturned?: number;
  name?: string;
  email?: string;
  confirmWrite?: boolean;
  customerFullName?: string;
  lines?: Array<Record<string, string | number>>;
  requestXml?: string;
  innerXml?: string;
  isWrite?: boolean;
  tail?: number;
};

export type BridgeResponse = {
  ok: boolean;
  action?: string;
  error?: string;
  [key: string]: unknown;
};

function powershellExe(): string {
  return process.env.QBDT_POWERSHELL?.trim() || "powershell.exe";
}

export async function invokeBridge(req: BridgeRequest): Promise<BridgeResponse> {
  const json = JSON.stringify(req);
  const ps = powershellExe();

  const b64 = Buffer.from(json, "utf8").toString("base64");

  return new Promise((resolve, reject) => {
    const child = spawn(
      ps,
      [
        "-NoProfile",
        "-NonInteractive",
        "-ExecutionPolicy",
        "Bypass",
        "-File",
        BRIDGE,
        "-RequestBase64",
        b64,
      ],
      {
        cwd: REPO_ROOT,
        windowsHide: true,
      }
    );

    let stdout = "";
    let stderr = "";
    child.stdout.setEncoding("utf8");
    child.stderr.setEncoding("utf8");
    child.stdout.on("data", (c) => {
      stdout += c;
    });
    child.stderr.on("data", (c) => {
      stderr += c;
    });

    child.on("error", reject);
    child.on("close", (code) => {
      const trimmed = stdout.trim();
      if (!trimmed) {
        reject(
          new Error(
            `Bridge returned empty stdout (exit ${code}). stderr: ${stderr || "(none)"}`
          )
        );
        return;
      }
      // Bridge may print warnings before JSON — take last JSON object line
      const lines = trimmed.split(/\r?\n/).filter((l) => l.trim().startsWith("{"));
      const payload = lines.length ? lines[lines.length - 1]! : trimmed;
      try {
        const parsed = JSON.parse(payload) as BridgeResponse;
        if (!parsed.ok) {
          reject(new Error(parsed.error || `Bridge action failed (exit ${code})`));
          return;
        }
        resolve(parsed);
      } catch (e) {
        reject(
          new Error(
            `Invalid bridge JSON (exit ${code}): ${String(e)}\nstdout: ${trimmed.slice(0, 800)}\nstderr: ${stderr}`
          )
        );
      }
    });
  });
}

export function textResult(data: unknown) {
  return {
    content: [
      {
        type: "text" as const,
        text: typeof data === "string" ? data : JSON.stringify(data, null, 2),
      },
    ],
  };
}

export function toolError(err: unknown) {
  const message = err instanceof Error ? err.message : String(err);
  return {
    isError: true as const,
    content: [
      {
        type: "text" as const,
        text: `${message}\n\nHints: QuickBooks Desktop must be running with a company open (or pass company/companyFile). Authorize app "qbdt-mcp" when prompted. Use qbdt_list_companies to discover .qbw files.`,
      },
    ],
  };
}
