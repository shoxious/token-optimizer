#!/usr/bin/env node
/**
 * token-optimizer-pro MCP Server
 *
 * Provides 4 tools that reduce Claude Code token usage at the tool-call level:
 *   - cache_response   → skip re-execution on identical inputs
 *   - compress_output  → strip noise from long outputs
 *   - log_sandbox      → capture logs to disk, return summary + path
 *   - symbol_index     → return function signatures, not full file bodies
 */

import { Server } from "@modelcontextprotocol/sdk/server/index.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
} from "@modelcontextprotocol/sdk/types.js";
import Database from "better-sqlite3";
import { createHash } from "crypto";
import { existsSync, mkdirSync, writeFileSync, readFileSync } from "fs";
import { join, resolve } from "path";
import { execSync } from "child_process";
import { tmpdir } from "os";

// ── Storage setup ─────────────────────────────────────────────────────────────

const DATA_DIR = join(process.env.HOME || tmpdir(), ".token-optimizer-pro");
if (!existsSync(DATA_DIR)) mkdirSync(DATA_DIR, { recursive: true });

const db = new Database(join(DATA_DIR, "cache.db"));
db.exec(`
  CREATE TABLE IF NOT EXISTS cache (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL,
    created_at INTEGER NOT NULL,
    ttl INTEGER NOT NULL DEFAULT 3600
  );
  CREATE TABLE IF NOT EXISTS symbol_index (
    file TEXT PRIMARY KEY,
    symbols TEXT NOT NULL,
    mtime INTEGER NOT NULL
  );
`);

// ── Helpers ───────────────────────────────────────────────────────────────────

function hashKey(input: string): string {
  return createHash("sha256").update(input).digest("hex").slice(0, 16);
}

function cacheGet(key: string): string | null {
  const row = db
    .prepare("SELECT value, created_at, ttl FROM cache WHERE key = ?")
    .get(key) as { value: string; created_at: number; ttl: number } | undefined;
  if (!row) return null;
  if (Date.now() / 1000 - row.created_at > row.ttl) {
    db.prepare("DELETE FROM cache WHERE key = ?").run(key);
    return null;
  }
  return row.value;
}

function cacheSet(key: string, value: string, ttl = 3600): void {
  db.prepare("INSERT OR REPLACE INTO cache (key, value, created_at, ttl) VALUES (?, ?, ?, ?)").run(
    key,
    value,
    Math.floor(Date.now() / 1000),
    ttl
  );
}

function compressText(text: string): string {
  const lines = text.split("\n");
  const seen = new Map<string, number>();
  const out: string[] = [];

  for (const line of lines) {
    const trimmed = line.trim();
    if (!trimmed) continue;

    // Skip common noise
    if (/^#\s*$/.test(trimmed)) continue;
    if (/^\s*(using|import|require)\s/.test(trimmed) && out.length > 20) continue;

    // Deduplicate with count
    const count = seen.get(trimmed) || 0;
    seen.set(trimmed, count + 1);
    if (count === 0) {
      out.push(line);
    } else if (count === 1) {
      out[out.length - 1] = `${line} [×${count + 1}]`;
    } else {
      out[out.length - 1] = out[out.length - 1].replace(/\[×\d+\]$/, `[×${count + 1}]`);
    }
  }

  return out.join("\n");
}

function extractSymbols(filePath: string): string {
  const abs = resolve(filePath);
  if (!existsSync(abs)) return `File not found: ${abs}`;

  const stat = require("fs").statSync(abs);
  const cached = db
    .prepare("SELECT symbols, mtime FROM symbol_index WHERE file = ?")
    .get(abs) as { symbols: string; mtime: number } | undefined;

  if (cached && cached.mtime === stat.mtimeMs) {
    return cached.symbols;
  }

  const content = readFileSync(abs, "utf8");
  const lines = content.split("\n");
  const symbols: string[] = [];

  // Language-agnostic signature extraction heuristics
  const patterns = [
    /^(export\s+)?(async\s+)?function\s+\w+/,        // JS/TS functions
    /^(export\s+)?(const|let|var)\s+\w+\s*=\s*(async\s+)?\(/, // arrow functions
    /^(export\s+)?(class|interface|type|enum)\s+\w+/, // TS types
    /^(pub\s+)?(async\s+)?fn\s+\w+/,                 // Rust
    /^def\s+\w+/,                                     // Python
    /^(public|private|protected|static).*\w+\s*\(/,  // Java/C#
    /^func\s+\w+/,                                    // Go
  ];

  lines.forEach((line, i) => {
    if (patterns.some((p) => p.test(line.trim()))) {
      symbols.push(`L${i + 1}: ${line.trim()}`);
    }
  });

  const result =
    symbols.length > 0
      ? `${abs} — ${symbols.length} symbols:\n${symbols.join("\n")}`
      : `${abs} — no symbols detected (${lines.length} lines)`;

  db.prepare("INSERT OR REPLACE INTO symbol_index (file, symbols, mtime) VALUES (?, ?, ?)").run(
    abs,
    result,
    stat.mtimeMs
  );

  return result;
}

// ── Server ────────────────────────────────────────────────────────────────────

const server = new Server(
  { name: "token-optimizer-pro", version: "1.0.0" },
  { capabilities: { tools: {} } }
);

server.setRequestHandler(ListToolsRequestSchema, async () => ({
  tools: [
    {
      name: "cache_response",
      description:
        "Cache an expensive tool result. Pass the command/query as `key` and result as `value`. On subsequent calls with the same key, returns cached value instantly — no re-execution.",
      inputSchema: {
        type: "object",
        properties: {
          key: { type: "string", description: "Unique identifier for this result (e.g. the command that produced it)" },
          value: { type: "string", description: "Result to cache. Omit to read from cache." },
          ttl: { type: "number", description: "Cache lifetime in seconds (default: 3600)" },
        },
        required: ["key"],
      },
    },
    {
      name: "compress_output",
      description:
        "Strip noise from long text outputs before they consume context. Removes blank lines, deduplicates repeated lines (with counts), and strips common boilerplate. Returns compressed text + savings stats.",
      inputSchema: {
        type: "object",
        properties: {
          text: { type: "string", description: "Raw output to compress" },
          label: { type: "string", description: "Optional label for stats line (e.g. 'cargo test output')" },
        },
        required: ["text"],
      },
    },
    {
      name: "log_sandbox",
      description:
        "Write a long log/output to disk instead of returning it in context. Returns a short summary + the file path. Claude can request the file later if needed.",
      inputSchema: {
        type: "object",
        properties: {
          content: { type: "string", description: "The full log/output to sandbox" },
          label: { type: "string", description: "Short label for the summary (e.g. 'npm test output')" },
          error_only: {
            type: "boolean",
            description: "If true, also return lines matching error/warning patterns",
          },
        },
        required: ["content", "label"],
      },
    },
    {
      name: "symbol_index",
      description:
        "Extract function/class/type signatures from a file without reading the full body. Returns a symbol map with line numbers. Use this instead of reading whole files in large codebases.",
      inputSchema: {
        type: "object",
        properties: {
          file: { type: "string", description: "Absolute or relative path to the file" },
        },
        required: ["file"],
      },
    },
  ],
}));

server.setRequestHandler(CallToolRequestSchema, async (request) => {
  const { name, arguments: args } = request.params;

  try {
    if (name === "cache_response") {
      const key = hashKey(args.key as string);
      if (args.value !== undefined) {
        cacheSet(key, args.value as string, (args.ttl as number) || 3600);
        return { content: [{ type: "text", text: `Cached. Key: ${key}` }] };
      } else {
        const hit = cacheGet(key);
        if (hit) return { content: [{ type: "text", text: `[CACHE HIT]\n${hit}` }] };
        return { content: [{ type: "text", text: `[CACHE MISS] Key: ${key}` }] };
      }
    }

    if (name === "compress_output") {
      const raw = args.text as string;
      const compressed = compressText(raw);
      const saved = Math.round((1 - compressed.length / raw.length) * 100);
      const label = args.label ? `${args.label} — ` : "";
      return {
        content: [
          {
            type: "text",
            text: `[${label}${saved}% compressed, ${raw.length}→${compressed.length} chars]\n\n${compressed}`,
          },
        ],
      };
    }

    if (name === "log_sandbox") {
      const content = args.content as string;
      const label = args.label as string;
      const ts = Date.now();
      const fname = `${ts}_${label.replace(/\W+/g, "_").slice(0, 40)}.log`;
      const fpath = join(DATA_DIR, "logs", fname);
      mkdirSync(join(DATA_DIR, "logs"), { recursive: true });
      writeFileSync(fpath, content, "utf8");

      const lines = content.split("\n");
      const errorLines = args.error_only
        ? lines.filter((l) => /error|warn|fail|exception|traceback/i.test(l))
        : [];

      const summary = [
        `[LOG SANDBOXED] ${label}`,
        `Lines: ${lines.length} | Size: ${Math.round(content.length / 1024)}KB`,
        `Path: ${fpath}`,
        errorLines.length > 0
          ? `\nErrors/Warnings (${errorLines.length}):\n${errorLines.slice(0, 20).join("\n")}`
          : "",
      ]
        .filter(Boolean)
        .join("\n");

      return { content: [{ type: "text", text: summary }] };
    }

    if (name === "symbol_index") {
      const result = extractSymbols(args.file as string);
      return { content: [{ type: "text", text: result }] };
    }

    return { content: [{ type: "text", text: `Unknown tool: ${name}` }], isError: true };
  } catch (err: unknown) {
    const msg = err instanceof Error ? err.message : String(err);
    return { content: [{ type: "text", text: `Error: ${msg}` }], isError: true };
  }
});

const transport = new StdioServerTransport();
await server.connect(transport);
