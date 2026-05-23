# Ollama setup

## Goal

Use ollama from this Mac (CLI + GUI) with one of the tailnet GPU boxes as the primary backend, falling back to a local server when remotes aren't reachable.

## Endpoints

- **Remote primary**: `nvidia6000` (`http://nvidia6000:11434`) — RTX 6000, linux
- **Remote alt**: `nvidia4090x2` (`http://nvidia4090x2:11434`) — dual 4090, linux
- **Local fallback**: `127.0.0.1:11434` (this Mac, 64 GB RAM)

Tailnet must be running for the remote hostnames to resolve — verify with `tailscale status`.

## Failover strategy

Manual switching via `OLLAMA_HOST` env var. Default points at remote; flip to local when remote is down. Tradeoff: less seamless than an auto-failover proxy, but every query's backend is obvious — no guessing which box ran a given prompt. Revisit if manual flipping becomes annoying enough to be worth the proxy complexity.

## Status (2026-05-23)

- [x] Tailscale running, both remotes reachable
- [x] Ollama 0.24.0 installed locally (`brew install --cask ollama-app`)
- [ ] Local server started — launch `Ollama.app` or run `ollama serve`
- [ ] Local fallback model pulled — plan: `gemma4:26b-a4b-it-q4_K_M` (~18 GB). 64 GB headroom is comfortable for Q4 but tight for Q8 once Chrome and friends are open.
- [ ] Shell helper added to `~/.zshrc` (snippet below)

## Shell helper (not yet installed in ~/.zshrc)

```sh
export OLLAMA_HOST=http://nvidia6000:11434   # default: remote
ollama-use() {
  case "$1" in
    local)  export OLLAMA_HOST=http://127.0.0.1:11434 ;;
    nv6000) export OLLAMA_HOST=http://nvidia6000:11434 ;;
    nv4090) export OLLAMA_HOST=http://nvidia4090x2:11434 ;;
    *)      echo "OLLAMA_HOST=$OLLAMA_HOST" ;;
  esac
}
```

`ollama-use local` flips the current shell to the local server; bare `ollama-use` prints what's active.

## Model inventory (snapshot 2026-05-23)

Check live with `curl http://<host>:11434/api/tags`. Snapshot only:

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
