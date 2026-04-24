# MCP Server Setup

The token-optimizer-pro MCP server adds four tools that reduce token usage at the tool-call level — on top of the baseline CLAUDE.md rules.

## Prerequisites

- Node.js >= 18
- Claude Code with MCP support

## Install

```bash
cd src/mcp-server
npm install
npm run build
```

## Register with Claude Code

### Global (all projects)

Edit `~/.claude/claude.json`:

```json
{
  "mcpServers": {
    "token-optimizer": {
      "command": "node",
      "args": ["/absolute/path/to/token-optimizer-pro/src/mcp-server/dist/index.js"],
      "env": {}
    }
  }
}
```

### Project-level only

Create `.claude/mcp.json` in your project root:

```json
{
  "mcpServers": {
    "token-optimizer": {
      "command": "node",
      "args": ["/absolute/path/to/token-optimizer-pro/src/mcp-server/dist/index.js"],
      "env": {}
    }
  }
}
```

Restart Claude Code after editing either file.

## Verify

In Claude Code, run: `/mcp` — you should see `token-optimizer` listed with 4 tools.

---

## Tools Reference

### `cache_response`

Stores expensive tool results in SQLite. On re-call with the same key, returns the cached value — no re-execution.

**When Claude uses it:** When it's about to run the same shell command, read the same file, or call the same API it already called this session.

```
# Store
cache_response(key="git log --oneline -20", value="<output>", ttl=1800)

# Retrieve
cache_response(key="git log --oneline -20")
→ [CACHE HIT] <output>
```

**Savings:** Eliminates 100% of token cost on repeated reads. Especially useful for large files read multiple times per session.

---

### `compress_output`

Strips noise from long outputs before they hit context: removes blank lines, deduplicates repeated lines with counts, filters common boilerplate.

```
compress_output(text="<500 lines of npm output>", label="npm install")
→ [npm install — 73% compressed, 12400→3300 chars]
  <compressed output>
```

**Savings:** 40–75% on noisy CLI outputs (build logs, dependency installs, verbose test output).

---

### `log_sandbox`

Writes a long log to disk instead of returning it in context. Returns a short summary + the file path. Claude can request the full file later if needed.

```
log_sandbox(content="<2000 lines of test output>", label="pytest run", error_only=true)
→ [LOG SANDBOXED] pytest run
  Lines: 2000 | Size: 84KB
  Path: ~/.token-optimizer-pro/logs/1714500000_pytest_run.log

  Errors/Warnings (3):
  FAILED tests/test_auth.py::test_login - AssertionError
  FAILED tests/test_api.py::test_rate_limit - TimeoutError
  WARNING deprecated usage at conftest.py:14
```

**Savings:** ~98% on large log outputs. Claude sees only the summary and errors; the full log is available on request.

---

### `symbol_index`

Extracts function/class/type signatures from a file without reading the full body. Returns a symbol map with line numbers.

```
symbol_index(file="src/controllers/auth.ts")
→ src/controllers/auth.ts — 8 symbols:
  L12: export async function login(req: Request, res: Response)
  L34: export async function logout(req: Request, res: Response)
  L51: export async function refreshToken(req: Request, res: Response)
  L78: function validateJWT(token: string): JWTPayload
  ...
```

**Savings:** ~95% on large files (800 lines → 8 lines of signatures). Claude can request specific function bodies only when it needs them.

---

## Data Storage

All cached data lives in `~/.token-optimizer-pro/`:

```
~/.token-optimizer-pro/
├── cache.db          ← SQLite (cached responses + symbol index)
└── logs/             ← sandboxed log files
    ├── 1714500000_pytest_run.log
    └── ...
```

Cache TTL defaults to 3600 seconds (1 hour). Override per call with the `ttl` parameter.

## Uninstall

```bash
# Remove MCP registration from ~/.claude/claude.json
# Delete cached data:
rm -rf ~/.token-optimizer-pro
```
