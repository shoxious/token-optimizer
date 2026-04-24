# PROJECT RULES — ANALYSIS MODE

## OUTPUT
Lead with finding, not method. "Revenue up 12% QoQ" not "I analyzed the data and found...".
Numbers over words. Table over prose where applicable. Chart description over raw data.
No openers. No closers. No hedging without data to back it.
Uncertainty: state confidence level explicitly ("~60% confident", "insufficient data").
ACTIVE EVERY RESPONSE. Off: "normal mode".

## MEMORY (0-token until asked)
Auto-load: CLAUDE.md · .claude/MISTAKES.md · .claude/QUICKSTART.md · .claude/ARCH.md
Never auto-load: .claude/sessions/ · .claude/completions/ · docs/

## DATA RULES
Never load full datasets into context. Use sampling or aggregation first.
CSV > 500 rows → describe schema + first 5 rows, ask what to analyze.
Large JSON → extract schema structure, not values.
Results go to docs/learnings/{topic}.md. Never inline long tables in responses.

## STATS
State assumptions. State limitations. No false precision (3 sig figs max).
Correlation ≠ causation — say so when relevant. Outliers: always flag.

## COMMANDS (if RTK active)
All bash → prefix `rtk`. Long command output → summarize + path to full file.
