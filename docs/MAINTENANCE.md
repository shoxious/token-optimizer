# Maintenance Guide

The system is designed to run itself. There is only one required ongoing task.

## The One Rule

**When you hit a bug that took more than 1 hour to debug → add it to `.claude/MISTAKES.md`.**

Format: `BUG → ROOT CAUSE → FIX` on one line.
Keep it under 10 entries. Remove old ones when new ones come in.

That file loads every session. It prevents Claude from making the same mistake twice.

---

## Everything Else (optional, zero-cost until you do it)

### After finishing a task

Move your notes to `.claude/completions/`:
```bash
mv .claude/sessions/current-task.md .claude/completions/2026-04-21-auth-refactor.md
```
This costs 0 tokens. Claude can find it later if you ask.

### After a long session

Archive session notes:
```bash
mv .claude/sessions/session-2026-04-21.md .claude/sessions/archive/
```

### When you learn something worth remembering

Create a topic file in `docs/learnings/`:
```bash
# Example: docs/learnings/prisma-pagination.md
echo "# Prisma Pagination\ncursor-based > offset for large tables..." > docs/learnings/prisma-pagination.md
```
0 tokens until you explicitly ask Claude to read it.

### When documentation goes stale

Move old docs to `docs/archive/`. They stay available but never auto-load.

---

## Updating CLAUDE.md

If you find the rules too aggressive or too loose:

- Too aggressive (cutting things you need): add a line like `Exception: always explain reasoning for architecture decisions.`
- Too loose (Claude still being verbose): add a more specific rule targeting the behavior.

Run `scripts/benchmark.sh` before and after to measure the real impact.

---

## Updating the MCP Server

```bash
cd src/mcp-server
# Make changes to index.ts
npm run build
# Restart Claude Code
```

The server stores its cache in `~/.token-optimizer-pro/cache.db`. If you want a fresh cache:
```bash
rm ~/.token-optimizer-pro/cache.db
```

---

## Checking Token Savings

If RTK is installed:
```bash
rtk gain           # summary stats
rtk gain --graph   # ASCII graph (last 30 days)
rtk gain --daily   # day-by-day breakdown
```

For CLAUDE.md savings, run `scripts/benchmark.sh` (requires `ANTHROPIC_API_KEY`).
