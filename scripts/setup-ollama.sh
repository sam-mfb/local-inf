#!/usr/bin/env bash
# setup-ollama.sh — install ollama and wire ~/.zshrc helpers from .env.
# Idempotent: safe to re-run after editing .env.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENV_FILE="$REPO_DIR/.env"
ENV_EXAMPLE="$REPO_DIR/.env.example"
ZSHRC="$HOME/.zshrc"
MARKER_START="# local-inf:ollama:start (managed by scripts/setup-ollama.sh)"
MARKER_END="# local-inf:ollama:end"

log()  { printf "→ %s\n" "$*"; }
warn() { printf "! %s\n" "$*"; }
die()  { printf "✗ %s\n" "$*" >&2; exit 1; }

# 1. Ensure .env exists; bootstrap from template if missing
if [[ ! -f "$ENV_FILE" ]]; then
  [[ -f "$ENV_EXAMPLE" ]] || die ".env.example missing — repo state broken"
  cp "$ENV_EXAMPLE" "$ENV_FILE"
  log "Created $ENV_FILE from .env.example."
  warn "Edit it with your real ollama hosts, then re-run this script."
  exit 0
fi

# 2. Load and validate .env
set -a
# shellcheck disable=SC1090
source "$ENV_FILE"
set +a
for var in OLLAMA_REMOTE_PRIMARY OLLAMA_REMOTE_ALT OLLAMA_LOCAL; do
  [[ -n "${!var:-}" ]] || die "$var missing or empty in $ENV_FILE"
done

# 3. Install ollama if missing
if command -v ollama >/dev/null 2>&1; then
  log "ollama already installed: $(ollama --version 2>&1 | tail -1)"
else
  command -v brew >/dev/null 2>&1 || die "Homebrew required but not found. Install: https://brew.sh"
  log "Installing ollama-app via brew…"
  brew install --cask ollama-app
fi

# 4. Build the managed block destined for ~/.zshrc.
#    Escaped \$ stays literal so zsh (not this script) expands at shell-startup time.
tmp_block=$(mktemp)
trap 'rm -f "$tmp_block" "$ZSHRC.tmp"' EXIT
{
  echo "$MARKER_START"
  cat <<EOF
LOCAL_INF_ENV="$ENV_FILE"
if [ -f "\$LOCAL_INF_ENV" ]; then
  set -a; . "\$LOCAL_INF_ENV"; set +a
  export OLLAMA_HOST="\$OLLAMA_REMOTE_PRIMARY"
  ollama-use() {
    case "\${1:-}" in
      local)   export OLLAMA_HOST="\$OLLAMA_LOCAL" ;;
      primary) export OLLAMA_HOST="\$OLLAMA_REMOTE_PRIMARY" ;;
      alt)     export OLLAMA_HOST="\$OLLAMA_REMOTE_ALT" ;;
      "")      echo "OLLAMA_HOST=\$OLLAMA_HOST" ;;
      http*)   export OLLAMA_HOST="\$1" ;;
      *)       echo "usage: ollama-use [local|primary|alt|<url>]" >&2; return 1 ;;
    esac
  }
fi
EOF
  echo "$MARKER_END"
} > "$tmp_block"

# 5. Splice block into ~/.zshrc — replace existing block if present, else append
touch "$ZSHRC"
if grep -qF "$MARKER_START" "$ZSHRC"; then
  awk -v start="$MARKER_START" -v end="$MARKER_END" -v blockfile="$tmp_block" '
    BEGIN {
      while ((getline line < blockfile) > 0) block = block line "\n"
      close(blockfile)
    }
    {
      if ($0 == start) { in_block = 1; printf "%s", block; next }
      if ($0 == end)   { in_block = 0; next }
      if (!in_block)   print
    }
  ' "$ZSHRC" > "$ZSHRC.tmp" && mv "$ZSHRC.tmp" "$ZSHRC"
  log "Updated managed block in $ZSHRC"
else
  printf "\n" >> "$ZSHRC"
  cat "$tmp_block" >> "$ZSHRC"
  log "Added managed block to $ZSHRC"
fi

# 6. Final checks
log "Done. Reload:  source ~/.zshrc"
log "Try:  ollama-use   →   ollama-use {local|primary|alt|<url>}"

if ! curl -sS --max-time 2 "$OLLAMA_LOCAL/api/version" >/dev/null 2>&1; then
  warn "Local ollama server not responding at $OLLAMA_LOCAL — open Ollama.app or run 'ollama serve'."
fi
