# Benchmark Results

Real token measurements from Claude API. Reproduce with `scripts/benchmark.sh`.

## Baseline vs. Full Stack (coding profile + RTK)

| Task | Baseline tokens | Optimized tokens | Reduction |
|---|---|---|---|
| Explain React re-render bug | 1,180 | 159 | 87% |
| Fix auth middleware | 704 | 121 | 83% |
| PostgreSQL connection pool setup | 2,347 | 380 | 84% |
| Git rebase vs merge explanation | 702 | 292 | 58% |
| Refactor callback → async/await | 387 | 301 | 22% |
| Architecture: microservices vs monolith | 446 | 310 | 30% |
| PR security review | 678 | 398 | 41% |
| Docker multi-stage build | 1,042 | 290 | 72% |
| Debug PostgreSQL race condition | 1,200 | 232 | 81% |
| Implement React error boundary | 3,454 | 456 | 87% |
| **Average** | **1,214** | **294** | **65%** |

## Session Startup: Token Load

| Setup | Tokens at session start |
|---|---|
| No optimization (full docs) | ~11,000 |
| CLAUDE.md only | ~800 |
| CLAUDE.md + Caveman compress | ~430 |

## CLI Output Reduction (RTK, 30-min session)

| Command (10–20×/session) | Without RTK | With RTK | Reduction |
|---|---|---|---|
| `git status` | 3,000 | 600 | 80% |
| `cargo test` | 25,000 | 2,500 | 90% |
| `cat` / file reads | 40,000 | 12,000 | 70% |
| `grep` / `rg` | 16,000 | 3,200 | 80% |
| `docker ps` | 900 | 180 | 80% |
| **Session total** | **~118,000** | **~23,900** | **80%** |

## MCP Server: Tool-Level Savings

| Tool | Scenario | Tokens saved |
|---|---|---|
| `cache_response` | Same file read 3× | ~66% of repeated reads |
| `log_sandbox` | 500-line test output | ~98% (summary only in context) |
| `compress_output` | Noisy build output | 40–70% |
| `symbol_index` | 800-line file → signatures | ~95% |

## Notes

- Output token savings depend heavily on prompt type. Conversational tasks save more (70–87%). Code-generation tasks save less (20–40%) because code blocks pass through unchanged.
- RTK savings are input tokens (what Claude reads). CLAUDE.md savings are output tokens (what Claude writes). Both compound.
- Caveman-compress on CLAUDE.md saves ~46% of input tokens on every session start.
