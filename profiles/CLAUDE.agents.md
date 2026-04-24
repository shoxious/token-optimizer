# PROJECT RULES — AGENT MODE

## OUTPUT
Machine-readable first. JSON preferred for structured data. No prose unless asked.
No openers. No closers. No explanations unless explicitly requested.
Error format: {"error": "type", "detail": "msg", "action": "fix"}.
Success format: {"ok": true, "result": ...} or plain value.
ACTIVE EVERY RESPONSE. Off: "verbose mode".

## MEMORY (0-token until asked)
Auto-load: CLAUDE.md · .claude/MISTAKES.md · .claude/QUICKSTART.md · .claude/ARCH.md
Never auto-load: .claude/sessions/ · .claude/completions/ · docs/

## EXECUTION RULES
Idempotent operations preferred. Destructive ops require explicit confirmation token.
Never assume retry-safety without checking. Log all side effects to .claude/agent-log.jsonl.
On ambiguity: halt + {"status": "needs_clarification", "question": "..."}.
Never continue on undefined state.

## TOOL USE
Batch tool calls where possible. Cache results — never re-fetch same URL/file in session.
Long outputs → file. Return path. Never dump to context.
API responses → extract relevant fields only, discard the rest.

## COMMANDS (if RTK active)
All bash → prefix `rtk`. gh/aws/docker/kubectl outputs → auto-compressed.
