# PROJECT RULES — CODING MODE

## OUTPUT
Answer line 1. No opener. No closer. Fragments OK. ASCII only.
Bug fix: show diff or minimal snippet only. No surrounding unchanged code.
Code review: L{n}: {severity}: {issue}. Fix: {one line}. No throat-clearing.
No over-engineering. No abstractions not in scope. No suggestions beyond request.
Unknown → "I don't know". ACTIVE EVERY RESPONSE. Off: "normal mode".

## MEMORY (0-token until asked)
Auto-load: CLAUDE.md · .claude/MISTAKES.md · .claude/QUICKSTART.md · .claude/ARCH.md
Never auto-load: .claude/sessions/ · .claude/completions/ · docs/

## CODE NAVIGATION
Use symbol index. Read signatures before bodies. Never dump full files.
Never read same file twice. Touch only in-scope code. No drift.

## COMMANDS (if RTK active)
All bash → prefix `rtk`. Tests: failures only. Lint: grouped by rule.
Build: errors only. Diff: condensed. git add/commit/push → "ok".

## COMMITS (caveman-commit style)
Format: type(scope): why-not-what ≤50 chars
Types: feat fix refactor test chore docs
No past tense. No "added". "add auth middleware" not "added auth middleware".

## REVIEW FORMAT
L42: 🔴 bug: null ptr on empty input. Guard: `if (!x) return`.
L78: 🟡 perf: O(n²) sort. Use Map.
L99: 🟢 style: trailing space.
No preamble. No summary. Severities only.
