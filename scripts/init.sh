#!/usr/bin/env bash
# token-optimizer-pro init.sh
# Sets up token optimization in any project. Idempotent — safe to re-run.

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${1:-$(pwd)}"
CLAUDE_DIR="$PROJECT_ROOT/.claude"
DOCS_DIR="$PROJECT_ROOT/docs"

# ── Colors ────────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'
info()    { echo -e "${CYAN}[token-optimizer]${NC} $*"; }
success() { echo -e "${GREEN}[token-optimizer]${NC} $*"; }
warn()    { echo -e "${YELLOW}[token-optimizer]${NC} $*"; }
err()     { echo -e "${RED}[token-optimizer]${NC} $*"; }

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  token-optimizer-pro setup"
echo "  Target: $PROJECT_ROOT"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# ── Detect framework ──────────────────────────────────────────────────────────
FRAMEWORK="unknown"
if [ -f "$PROJECT_ROOT/next.config.js" ] || [ -f "$PROJECT_ROOT/next.config.ts" ]; then
  FRAMEWORK="nextjs"
elif [ -f "$PROJECT_ROOT/nuxt.config.ts" ] || [ -f "$PROJECT_ROOT/nuxt.config.js" ]; then
  FRAMEWORK="nuxt"
elif [ -f "$PROJECT_ROOT/angular.json" ]; then
  FRAMEWORK="angular"
elif [ -f "$PROJECT_ROOT/Cargo.toml" ]; then
  FRAMEWORK="rust"
elif [ -f "$PROJECT_ROOT/go.mod" ]; then
  FRAMEWORK="go"
elif [ -f "$PROJECT_ROOT/requirements.txt" ] || [ -f "$PROJECT_ROOT/pyproject.toml" ]; then
  FRAMEWORK="python"
elif [ -f "$PROJECT_ROOT/Gemfile" ]; then
  FRAMEWORK="rails"
elif [ -f "$PROJECT_ROOT/pom.xml" ] || [ -f "$PROJECT_ROOT/build.gradle" ]; then
  FRAMEWORK="java"
elif [ -f "$PROJECT_ROOT/package.json" ]; then
  FRAMEWORK="node"
fi
info "Detected framework: $FRAMEWORK"

# ── Pick profile ──────────────────────────────────────────────────────────────
echo ""
echo "Pick a CLAUDE.md profile:"
echo "  1) default   — works for any project"
echo "  2) coding    — optimized for dev/code-review (recommended for most)"
echo "  3) agents    — automation pipelines, multi-agent"
echo "  4) analysis  — data analysis, research"
echo ""
read -rp "Profile [1-4, default 2]: " profile_choice
profile_choice="${profile_choice:-2}"

case "$profile_choice" in
  1) PROFILE="default" ;;
  3) PROFILE="agents" ;;
  4) PROFILE="analysis" ;;
  *) PROFILE="coding" ;;
esac
info "Using profile: $PROFILE"

# ── Backup existing CLAUDE.md ─────────────────────────────────────────────────
if [ -f "$PROJECT_ROOT/CLAUDE.md" ]; then
  BACKUP="$PROJECT_ROOT/CLAUDE.original.md"
  warn "Existing CLAUDE.md found — backing up to CLAUDE.original.md"
  cp "$PROJECT_ROOT/CLAUDE.md" "$BACKUP"
fi

# ── Copy profile ──────────────────────────────────────────────────────────────
cp "$SCRIPT_DIR/../profiles/CLAUDE.${PROFILE}.md" "$PROJECT_ROOT/CLAUDE.md"
success "Created CLAUDE.md"

# ── Create .claudeignore ──────────────────────────────────────────────────────
if [ ! -f "$PROJECT_ROOT/.claudeignore" ]; then
  cp "$SCRIPT_DIR/../.claudeignore" "$PROJECT_ROOT/.claudeignore"
  success "Created .claudeignore"
else
  warn ".claudeignore exists — skipping (check manually)"
fi

# ── Create directory structure ────────────────────────────────────────────────
mkdir -p \
  "$CLAUDE_DIR/sessions/archive" \
  "$CLAUDE_DIR/completions" \
  "$DOCS_DIR/learnings" \
  "$DOCS_DIR/archive"

# ── Create .claude/ files ─────────────────────────────────────────────────────
PROJECT_NAME="$(basename "$PROJECT_ROOT")"

if [ ! -f "$CLAUDE_DIR/MISTAKES.md" ]; then
cat > "$CLAUDE_DIR/MISTAKES.md" << EOF
# CRITICAL MISTAKES — $PROJECT_NAME
# Bugs that took >1h to debug. Max 10 entries.
# Format: BUG → ROOT CAUSE → FIX

<!-- Add your entries here. Examples: -->
<!-- N+1 queries in list views → missing eager loading → add .includes() / .select_related() -->
<!-- Auth token not refreshed → middleware order wrong → move refresh before guard middleware -->
EOF
  success "Created .claude/MISTAKES.md"
fi

if [ ! -f "$CLAUDE_DIR/QUICKSTART.md" ]; then
  # Auto-detect common commands
  DEV_CMD="[fill in]"
  TEST_CMD="[fill in]"
  LINT_CMD="[fill in]"
  BUILD_CMD="[fill in]"

  if [ -f "$PROJECT_ROOT/package.json" ]; then
    DEV_CMD="npm run dev"
    TEST_CMD="npm test"
    LINT_CMD="npm run lint"
    BUILD_CMD="npm run build"
  fi
  if [ "$FRAMEWORK" = "rust" ]; then
    DEV_CMD="cargo run"
    TEST_CMD="cargo test"
    LINT_CMD="cargo clippy"
    BUILD_CMD="cargo build --release"
  fi
  if [ "$FRAMEWORK" = "go" ]; then
    DEV_CMD="go run ."
    TEST_CMD="go test ./..."
    LINT_CMD="golangci-lint run"
    BUILD_CMD="go build -o bin/ ./..."
  fi
  if [ "$FRAMEWORK" = "python" ]; then
    DEV_CMD="python -m uvicorn main:app --reload"
    TEST_CMD="pytest"
    LINT_CMD="ruff check ."
    BUILD_CMD="[fill in]"
  fi

cat > "$CLAUDE_DIR/QUICKSTART.md" << EOF
# QUICKSTART — $PROJECT_NAME

dev:    $DEV_CMD
test:   $TEST_CMD
lint:   $LINT_CMD
build:  $BUILD_CMD
db:     [fill in]
deploy: [fill in]
EOF
  success "Created .claude/QUICKSTART.md"
fi

if [ ! -f "$CLAUDE_DIR/ARCH.md" ]; then
cat > "$CLAUDE_DIR/ARCH.md" << EOF
# ARCHITECTURE — $PROJECT_NAME

entry:       [fill in]
controllers: [fill in]
models/db:   [fill in]
auth:        [fill in]
api routes:  [fill in]
config:      [fill in]
tests:       [fill in]
EOF
  success "Created .claude/ARCH.md"
fi

# ── .gitignore: add session archive ──────────────────────────────────────────
GITIGNORE="$PROJECT_ROOT/.gitignore"
if [ -f "$GITIGNORE" ]; then
  if ! grep -q ".claude/sessions/archive" "$GITIGNORE"; then
    echo "" >> "$GITIGNORE"
    echo "# token-optimizer-pro: session archive (local only)" >> "$GITIGNORE"
    echo ".claude/sessions/archive/" >> "$GITIGNORE"
    success "Updated .gitignore"
  fi
fi

# ── Optional: MCP server ──────────────────────────────────────────────────────
echo ""
read -rp "Install MCP server? (adds caching + compression tools) [y/N]: " install_mcp
if [[ "$install_mcp" =~ ^[Yy]$ ]]; then
  MCP_DIR="$SCRIPT_DIR/../src/mcp-server"
  if command -v node &>/dev/null && [ "$(node -e 'process.exit(parseInt(process.version.slice(1)) >= 18 ? 0 : 1)' && echo ok)" = "ok" ] 2>/dev/null || node --version | grep -qE 'v(1[89]|[2-9][0-9])'; then
    info "Building MCP server..."
    cd "$MCP_DIR"
    npm install --silent
    npm run build --silent
    cd "$PROJECT_ROOT"

    # Write MCP config
    MCP_CONFIG="$HOME/.claude/claude.json"
    ABS_MCP_PATH="$MCP_DIR/dist/index.js"

    if [ -f "$MCP_CONFIG" ]; then
      warn "MCP config exists at $MCP_CONFIG"
      warn "Add manually:"
      echo ""
      echo '  "token-optimizer": {'
      echo '    "command": "node",'
      echo "    \"args\": [\"$ABS_MCP_PATH\"],"
      echo '    "env": {}'
      echo '  }'
    else
      mkdir -p "$(dirname "$MCP_CONFIG")"
      cat > "$MCP_CONFIG" << EOF
{
  "mcpServers": {
    "token-optimizer": {
      "command": "node",
      "args": ["$ABS_MCP_PATH"],
      "env": {}
    }
  }
}
EOF
      success "MCP server registered at $MCP_CONFIG"
    fi
  else
    err "Node.js >= 18 required for MCP server. Install it and run: cd src/mcp-server && npm install && npm run build"
  fi
fi

# ── Optional: RTK ─────────────────────────────────────────────────────────────
echo ""
read -rp "Install RTK CLI proxy? (60-90% reduction on bash outputs) [y/N]: " install_rtk
if [[ "$install_rtk" =~ ^[Yy]$ ]]; then
  if command -v brew &>/dev/null; then
    info "Installing RTK via Homebrew..."
    brew install rtk && rtk init -g
    success "RTK installed. Restart Claude Code to activate."
  elif command -v cargo &>/dev/null; then
    info "Installing RTK via cargo..."
    cargo install --git https://github.com/rtk-ai/rtk
    rtk init -g
    success "RTK installed. Restart Claude Code to activate."
  else
    info "Installing RTK via script..."
    curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/refs/heads/master/install.sh | sh
    export PATH="$HOME/.local/bin:$PATH"
    rtk init -g
    success "RTK installed. Restart Claude Code to activate."
  fi
fi

# ── Done ──────────────────────────────────────────────────────────────────────
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo -e "${GREEN}  Setup complete!${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Next steps:"
echo "  1. Fill in .claude/ARCH.md    ← where your code lives"
echo "  2. Fill in .claude/QUICKSTART.md ← your daily commands"
echo "  3. Start Claude Code — session loads ~800 tokens instead of thousands"
echo ""
echo "  Maintenance: add bugs to .claude/MISTAKES.md when you find them"
echo ""
