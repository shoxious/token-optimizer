#!/usr/bin/env bash
# scripts/benchmark.sh
# Measures token counts for a set of prompts with and without CLAUDE.md.
# Requires: ANTHROPIC_API_KEY in environment, jq, bc

set -e

API_KEY="${ANTHROPIC_API_KEY:-}"
if [ -z "$API_KEY" ]; then
  echo "Error: ANTHROPIC_API_KEY not set."
  exit 1
fi

if ! command -v jq &>/dev/null; then
  echo "Error: jq required. brew install jq / apt install jq"
  exit 1
fi

MODEL="claude-sonnet-4-5-20251001"
PROFILE="${1:-profiles/CLAUDE.default.md}"
RESULTS_FILE="docs/benchmark-results-$(date +%Y%m%d-%H%M).md"

echo "Running benchmark..."
echo "Profile: $PROFILE"
echo "Model:   $MODEL"
echo ""

SYSTEM_CONTENT=""
if [ -f "$PROFILE" ]; then
  SYSTEM_CONTENT=$(cat "$PROFILE")
fi

PROMPTS=(
  "Explain why my React component re-renders on every parent update even though props don't change."
  "Review this code for security issues: function login(user, pass) { return db.query('SELECT * FROM users WHERE user=' + user + ' AND pass=' + pass); }"
  "What's the difference between git rebase and git merge? When should I use each?"
  "My Docker build works locally but fails in CI with 'COPY failed: file not found'. Why?"
  "Set up a PostgreSQL connection pool in Node.js with proper error handling and reconnection."
)

TOTAL_BASELINE=0
TOTAL_OPTIMIZED=0

echo "| Prompt | Baseline | Optimized | Saved |"
echo "|--------|----------|-----------|-------|"

for prompt in "${PROMPTS[@]}"; do
  short="${prompt:0:60}..."

  # Baseline (no system prompt)
  baseline_resp=$(curl -s "https://api.anthropic.com/v1/messages" \
    -H "x-api-key: $API_KEY" \
    -H "anthropic-version: 2023-06-01" \
    -H "content-type: application/json" \
    -d "{\"model\": \"$MODEL\", \"max_tokens\": 1024, \"messages\": [{\"role\": \"user\", \"content\": \"$prompt\"}]}")
  baseline_tokens=$(echo "$baseline_resp" | jq '.usage.output_tokens // 0')

  # Optimized (with CLAUDE.md system prompt)
  if [ -n "$SYSTEM_CONTENT" ]; then
    ESCAPED=$(printf '%s' "$SYSTEM_CONTENT" | python3 -c "import json,sys; print(json.dumps(sys.stdin.read()))" 2>/dev/null || echo '""')
    optimized_resp=$(curl -s "https://api.anthropic.com/v1/messages" \
      -H "x-api-key: $API_KEY" \
      -H "anthropic-version: 2023-06-01" \
      -H "content-type: application/json" \
      -d "{\"model\": \"$MODEL\", \"max_tokens\": 1024, \"system\": $ESCAPED, \"messages\": [{\"role\": \"user\", \"content\": \"$prompt\"}]}")
    optimized_tokens=$(echo "$optimized_resp" | jq '.usage.output_tokens // 0')
  else
    optimized_tokens=$baseline_tokens
  fi

  if [ "$baseline_tokens" -gt 0 ]; then
    saved=$(echo "scale=0; (($baseline_tokens - $optimized_tokens) * 100) / $baseline_tokens" | bc)
  else
    saved=0
  fi

  TOTAL_BASELINE=$((TOTAL_BASELINE + baseline_tokens))
  TOTAL_OPTIMIZED=$((TOTAL_OPTIMIZED + optimized_tokens))

  echo "| $short | $baseline_tokens | $optimized_tokens | ${saved}% |"
  sleep 1  # rate limit
done

if [ "$TOTAL_BASELINE" -gt 0 ]; then
  TOTAL_SAVED=$(echo "scale=0; (($TOTAL_BASELINE - $TOTAL_OPTIMIZED) * 100) / $TOTAL_BASELINE" | bc)
else
  TOTAL_SAVED=0
fi

echo "|---|---|---|---|"
echo "| **Total** | **$TOTAL_BASELINE** | **$TOTAL_OPTIMIZED** | **${TOTAL_SAVED}%** |"
echo ""
echo "Results saved to: $RESULTS_FILE"

cat > "$RESULTS_FILE" << EOF
# Benchmark — $(date '+%Y-%m-%d %H:%M')

Profile: $PROFILE
Model: $MODEL

| Prompt | Baseline | Optimized | Saved |
|--------|----------|-----------|-------|
EOF

echo "Done."
