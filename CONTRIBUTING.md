# Contributing to token-optimizer-pro

Thanks for wanting to contribute.

## What's most useful

**1. Framework-specific MISTAKES.md examples**
The highest-value contribution. If you have a `MISTAKES.md` that saved you real time, add it to `examples/`. Format: `{framework}-mistakes.md`.

**2. Profile improvements**
If you find the CLAUDE.md profiles too strict or too loose for a specific use case, open a PR with a concrete before/after benchmark (word count or token count).

**3. MCP server tools**
New tools in `src/mcp-server/index.ts` are welcome if they address a specific token waste pattern not covered by the existing 4 tools. Include a description of what token waste the tool targets and roughly how much it saves.

**4. New profiles**
If you work in a domain not covered (e.g. mobile, embedded, ML training), a new profile in `profiles/` is welcome. Follow the existing format: dense, caveman-adjacent, ASCII-only output rules.

## How to contribute

1. Fork the repo
2. Create a branch: `git checkout -b feat/your-thing`
3. Make your change
4. Commit: `type(scope): what and why` (conventional commits)
5. Open a PR

## What not to submit

- Changes that make CLAUDE.md more verbose (the whole point is terseness)
- New dependencies in the MCP server without strong justification
- Framework examples without real token counts

## Bug reports

Include:
- What you expected Claude to do
- What it actually did
- Which profile you're using
- Framework/language
