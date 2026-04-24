# token-optimizer-pro

**85–98% weniger Token in Claude Code. Ein Befehl. Läuft danach automatisch.**

---

## Installation

```bash
git clone https://github.com/shoxious/token-optimizer
cd token-optimizer
bash scripts/init.sh /pfad/zu/deinem/projekt
```

Das war's. Das Script richtet alles ein.

---

## Was passiert beim Setup?

Das Script erkennt dein Framework (Next.js, Rust, Go, Python, …), fragt dich welches Profil du willst und erstellt dann in **deinem Projekt**:

```
dein-projekt/
├── CLAUDE.md                  ← lädt bei jeder Session (~800 Token statt 11.000)
├── .claudeignore              ← blockiert alte Docs vom Auto-Laden
│
├── .claude/
│   ├── MISTAKES.md            ← deine kritischen Bugs, lädt jede Session
│   ├── QUICKSTART.md          ← deine täglichen Befehle
│   └── ARCH.md                ← wo dein Code liegt
│
└── docs/
    ├── learnings/             ← Topic-Docs (0 Token bis du sie anforderst)
    └── archive/               ← alte Docs (0 Token)
```

Nach dem Setup: `.claude/ARCH.md` und `.claude/QUICKSTART.md` kurz ausfüllen (2 Minuten).

---

## Was bringt das konkret?

| Was | Vorher | Nachher |
|---|---|---|
| Token beim Session-Start | ~11.000 | ~800 |
| Tokens pro Antwort (Erklärungen) | ~1.200 | ~294 |
| Tokens pro Antwort (Code Review) | ~120 Wörter | ~30 Wörter |
| CLI-Output (z.B. `cargo test`) | ~25.000 | ~2.500 |

Claude antwortet kürzer, schneller und ohne Fülltext — bei gleicher technischer Präzision.

---

## Profile wählen

Das Script fragt dich welches Profil du willst. Du kannst es auch manuell kopieren:

```bash
# Für Code-Projekte (empfohlen für die meisten)
cp profiles/CLAUDE.coding.md /dein-projekt/CLAUDE.md

# Für Automatisierung / Multi-Agent
cp profiles/CLAUDE.agents.md /dein-projekt/CLAUDE.md

# Für Data-Analyse / Research
cp profiles/CLAUDE.analysis.md /dein-projekt/CLAUDE.md

# Universal (funktioniert für alles)
cp profiles/CLAUDE.default.md /dein-projekt/CLAUDE.md
```

---

## Optional: MCP Server (+Caching & Komprimierung)

Der MCP Server fügt vier Tools hinzu die direkt auf Tool-Call-Ebene Token sparen:

| Tool | Was es macht | Einsparung |
|---|---|---|
| `cache_response` | Wiederholt nichts — cached Ergebnisse in SQLite | 100% auf Wiederholungen |
| `log_sandbox` | Speichert Logs auf Disk, gibt nur Summary zurück | ~98% |
| `compress_output` | Entfernt Rauschen aus langen Outputs | 40–75% |
| `symbol_index` | Gibt nur Funktions-Signaturen zurück, nicht den Body | ~95% |

### Installieren

```bash
cd src/mcp-server
npm install
npm run build
```

### Mit Claude Code verbinden

Füge das in `~/.claude/claude.json` ein:

```json
{
  "mcpServers": {
    "token-optimizer": {
      "command": "node",
      "args": ["/absoluter/pfad/zu/token-optimizer-pro/src/mcp-server/dist/index.js"],
      "env": {}
    }
  }
}
```

Claude Code neu starten. Fertig.

---

## Optional: RTK — Rust Token Killer

RTK ist ein CLI-Proxy der alle Bash-Befehle abfängt und die Outputs vor Claude filtert. 60–90% Reduktion auf alles was Claude aus dem Terminal liest.

```bash
# macOS
brew install rtk && rtk init -g

# Linux
curl -fsSL https://raw.githubusercontent.com/rtk-ai/rtk/master/install.sh | sh
rtk init -g
```

Claude Code neu starten. Danach läuft es komplett automatisch — `git status` wird intern zu `rtk git status`, Claude sieht nur den komprimierten Output.

Einsparungen checken: `rtk gain`

---

## Optional: Caveman Plugin

Macht Claude-Antworten noch kürzer durch komprimierte Sprache. 65–75% weniger Output-Token zusätzlich zur CLAUDE.md-Baseline.

```bash
claude plugin marketplace add JuliusBrussee/caveman
claude plugin install caveman@caveman
```

Aktivieren: `/caveman` | `/caveman ultra` | `/caveman lite`
Deaktivieren: `normal mode`

CLAUDE.md selbst komprimieren (−46% Input-Token beim Session-Start):
```
/caveman:compress CLAUDE.md
```

---

## Wartung

**Eine einzige laufende Aufgabe:**

Wenn du einen Bug debuggt hast der mehr als 1 Stunde gedauert hat → trage ihn in `.claude/MISTAKES.md` ein. Diese Datei lädt jede Session und verhindert denselben Fehler wieder.

Format: `BUG → URSACHE → FIX`

```
N+1 queries in List-Views → fehlendes .include() → immer eager-load in Index-Actions
Auth-Cookie in Prod nicht gesetzt → SameSite=Lax bei Cross-Origin → SameSite=None;Secure verwenden
```

Alles andere läuft von selbst oder kostet nichts bis du es brauchst.

---

## Benchmarks

Vollständige Messungen mit echten Token-Counts: [docs/BENCHMARK.md](docs/BENCHMARK.md)

Eigene Benchmarks messen (braucht `ANTHROPIC_API_KEY`):
```bash
ANTHROPIC_API_KEY=sk-... bash scripts/benchmark.sh
```

---

## Credits

Basiert auf Ideen aus:
[caveman](https://github.com/JuliusBrussee/caveman) ·
[RTK](https://github.com/rtk-ai/rtk) ·
[claude-token-optimizer](https://github.com/nadimtuhin/claude-token-optimizer) ·
[claude-token-efficient](https://github.com/drona23/claude-token-efficient) ·
[token-optimizer-mcp](https://github.com/ooples/token-optimizer-mcp) ·
[code-review-graph](https://github.com/tirth8205/code-review-graph) ·
[token-savior](https://github.com/mibayy/token-savior)

---

MIT License
