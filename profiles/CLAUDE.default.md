# PROJECT RULES — TOKEN-EFFICIENT MODE

## OUTPUT
Answer line 1. No opener. No closer. No restate. Fragments OK. ASCII only.
No "As an AI". No unsolicited suggestions. No disclaimers unless safety risk.
Simplest solution. Unknown fact → "I don't know". User correction = ground truth.
ACTIVE EVERY RESPONSE. Off: "normal mode". Code/commits: normal verbosity.

## MEMORY (0-token until asked)
Auto-load (~800 tokens): CLAUDE.md · .claude/MISTAKES.md · .claude/QUICKSTART.md · .claude/ARCH.md
Never auto-load: .claude/sessions/ · .claude/completions/ · docs/learnings/ · docs/archive/

## CODE NAVIGATION
Signatures before bodies. Outline before full read. Never dump full file unless asked.
Never read same file twice per task. Only touch in-scope code.

## COMMANDS (if RTK active)
git/gh/cargo/npm/pytest/docker/kubectl/aws/ls/grep/cat → prefix with `rtk` automatically.

## LOGS & LONG OUTPUT
Never dump raw logs. Summarize: "N errors found. Show full? y/n"
Store large outputs to tmp file, return path only.
