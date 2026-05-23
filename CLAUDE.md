# local-inf

Personal notebook + script vault for local LLM inference. Real inference runs on remote GPU boxes on tailnet (see `notes/ollama-setup.md`); this repo holds the scaffolding: notes, configs, scripts, experiment logs.

## Layout

- `notes/` — markdown notes on setup, decisions, model evaluations, anything reference-worthy
- `scripts/` — shell scripts and small CLI tools

## Conventions

- **Commit frequently.** When a note is useful enough to write, it's useful enough to commit. Don't accumulate uncommitted scratch — small, focused commits beat heroic ones.
- Notes should be self-contained enough to be useful months later. Date entries when temporality matters.
- Scripts get a one-line purpose comment near the top. Skip more unless non-obvious.
- No secrets in this repo. Tailnet hostnames are fine; API keys, tokens, and credentials are not.

Auto-memory at `~/.claude/projects/-Users-sam-local-inf/memory/` is for user preferences and cross-session context — don't duplicate things already in CLAUDE.md or `notes/`.
