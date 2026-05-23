# Ollama setup

## Goal

Use ollama from this Mac (CLI + GUI) with one of the tailnet GPU boxes as the primary backend, falling back to a local server when remotes aren't reachable.

## Bootstrap

```sh
cp .env.example .env && $EDITOR .env   # set the three OLLAMA_* URLs
./scripts/setup-ollama.sh              # installs ollama if missing, wires ~/.zshrc
source ~/.zshrc
```

What the script does:
- Bootstraps `.env` from `.env.example` if missing (and exits, asking you to edit it)
- Validates the three required keys (`OLLAMA_REMOTE_PRIMARY`, `OLLAMA_REMOTE_ALT`, `OLLAMA_LOCAL`) are set
- Installs `ollama-app` via Homebrew if `ollama` isn't on `PATH`
- Splices a managed block into `~/.zshrc` between `# local-inf:ollama:start` and `# local-inf:ollama:end` markers. Re-running the script replaces the block, never duplicates it.
- Warns if the local ollama server isn't responding (open `Ollama.app` or run `ollama serve`)

## Shell helper

After `source ~/.zshrc`:

| command | effect |
| --- | --- |
| `ollama-use` | prints current `OLLAMA_HOST` |
| `ollama-use primary` | switch to `$OLLAMA_REMOTE_PRIMARY` |
| `ollama-use alt`     | switch to `$OLLAMA_REMOTE_ALT` |
| `ollama-use local`   | switch to `$OLLAMA_LOCAL` |
| `ollama-use http://x:11434` | switch to an arbitrary URL |

The default on shell startup is `$OLLAMA_REMOTE_PRIMARY`. Each terminal tab has its own `OLLAMA_HOST` — switching in one tab doesn't affect others. GUIs (Ollama.app, Msty, Enchanted, etc.) don't read shell env vars; set the server URL in each app's settings.

## Failover strategy

Manual switching via `OLLAMA_HOST`. Default is the remote primary; flip to `local` when remote is down. Tradeoff: less seamless than an auto-failover proxy, but every query's backend is obvious — no guessing which box ran a given prompt. Revisit if manual flipping becomes annoying enough to justify the proxy complexity.

## Endpoints (see `.env` for live values)

- **Remote primary**: `nvidia6000` — RTX 6000, linux
- **Remote alt**: `nvidia4090x2` — dual 4090, linux
- **Local fallback**: this Mac, 64 GB RAM

Tailnet must be running for the remote hostnames to resolve — verify with `tailscale status`.

## Status (2026-05-23)

- [x] Tailscale running, both remotes reachable
- [x] Ollama 0.24.0 installed locally
- [x] Local server running (`Ollama.app` launched, serves on `:11434`)
- [x] Local fallback models pulled: `gemma4:26b-a4b-it-q4_K_M` (17 GB) and `gemma4:26b-a4b-it-q8_0` (28 GB)
- [x] `.env` / `.env.example` / `scripts/setup-ollama.sh` in place; `~/.zshrc` wired

## Model inventory (snapshot 2026-05-23)

Check live with `curl http://<host>:11434/api/tags`. Snapshot only.

**local (this Mac)**
- gemma4:26b-a4b-it-q8_0 (28 GB)
- gemma4:26b-a4b-it-q4_K_M (17 GB)
- gemma4:26b-mlx-bf16 (51 GB)

**nvidia6000**
- gemma4:31b-it-q8_0 (33.8 GB)
- gemma4:26b-a4b-it-q8_0 (28.1 GB)
- gemma4:26b-a4b-it-q4_K_M (18.0 GB)

**nvidia4090x2**
- gemma4:31b-it-q8_0 (33.8 GB)
- gemma4:31b-it-q4_K_M (19.9 GB)
- gemma4:26b-a4b-it-q8_0 (28.1 GB)
- gemma4:26b-a4b-it-q4_K_M (18.0 GB)
- llama3.2:latest (2.0 GB)

## Notes

- `~/.ollama` is at 91 GB across ~1000 blobs but only 3 models show in `ollama list`. The high blob count is legit, not orphans: `gemma4:26b-mlx-bf16` is an MLX-format model with 991 sharded weight files. Ran `scripts/clean-orphan-blobs.sh` on 2026-05-23 and it found zero orphans.
- A few older tags (`gemma:best`, `gemma4:26b`, `gemma4:latest`) that showed up in early `ollama list` output disappeared after the `brew reinstall` 0.20.2 → 0.24.0. Their blobs were apparently either shared with surviving models (so the tag deletion freed nothing) or already cleaned up — no orphan trail left.
- If disk gets tight: real lever is `ollama rm <model>`, not blob pruning. Biggest single win would be `ollama rm gemma4:26b-mlx-bf16` (51 GB) if MLX weights aren't being used.
