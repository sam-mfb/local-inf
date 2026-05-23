# local-inf

Personal notebook + script vault for local LLM inference. Real inference runs on remote GPU boxes on tailnet (see `notes/ollama-setup.md`); this repo holds the scaffolding: notes, configs, scripts, experiment logs.

## Layout

- `notes/` — markdown notes on setup, decisions, model evaluations, anything reference-worthy
- `scripts/` — shell scripts and small CLI tools

## Bootstrap on a fresh machine

```sh
git clone <this-repo> && cd local-inf
cp .env.example .env && $EDITOR .env   # fill in real ollama hosts
./scripts/setup-ollama.sh              # installs ollama (if missing) + wires ~/.zshrc
source ~/.zshrc
```

The setup script is idempotent — re-run after editing `.env` and the managed block in `~/.zshrc` is replaced, not duplicated.

## Conventions

- **Config in `.env`** (gitignored), template in `.env.example` (committed). Real hostnames, tokens, paths live in `.env`; scripts source it. Setup scripts should refuse to run on a missing `.env` and bootstrap one from the example.
- **Commit frequently.** When a note is useful enough to write, it's useful enough to commit. Don't accumulate uncommitted scratch — small, focused commits beat heroic ones.
- Notes should be self-contained enough to be useful months later. Date entries when temporality matters.
- Scripts get a one-line purpose comment near the top. Skip more unless non-obvious. Setup scripts go in `scripts/` and should be idempotent.
- No secrets in this repo. Tailnet hostnames are fine; API keys, tokens, and credentials are not.

Auto-memory at `~/.claude/projects/-Users-sam-local-inf/memory/` is for user preferences and cross-session context — don't duplicate things already in CLAUDE.md or `notes/`.
