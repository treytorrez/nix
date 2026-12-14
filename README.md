# NixOS Config

Multi-host NixOS flake (`laptop`, `desktop`, `server`).

## Usage

```bash
# Stages all changes, runs nixos-rebuild switch, commits on success, stashes on failure
update

# Manual rebuild
sudo nixos-rebuild switch --flake /etc/nixos#$(hostname)

# Test shell startup & tmux grouping
zsh tests/zsh-startup.zsh
zsh tests/tmux-grouping.zsh
```

## Tools & Scripts

| Command | Source | Description |
|---|---|---|
| `update` | `packages/git-autocommit.nix` | Stage, rebuild, auto-commit (or `git stash` on failure) |
| `new-nix-shell` | `packages/new-nix-shell.nix` | `fzf` template generator for `shell.nix` |
| `lsdot` | `packages/lsdot.nix` | `ls` wrapper that dims dotfiles on a separate header line |
| `focus [on\|off\|status]` | `modules/system/focus-mode.nix` | Toggle app wrappers + Unbound DNS blocklist (`modules/system/focus-blacklist.nix`) |

## Hosts

| Host | Hardware | Notes |
|---|---|---|
| `laptop` | AMD (RX 6800S + 680M) | Daily driver, `llama-server` (ROCm pinned to dGPU), Goodix fingerprint, Podman |
| `desktop` | 27" late-2013 iMac | Broadcom `wl` WiFi, kernel pinned to `linux_7_2` |
| `server` | Dell Precision 7720 (NVIDIA legacy 580) | `llama-server`, SearXNG, Actual, nginx (`*.home.trey.computer`), CUDA cache |

## Layout

- `flake.nix` — inputs, overlays (`emacs-overlay`, `nixvim`), `mkHost`
- `hosts/<host>/default.nix` — host-specific imports, hardware, sops, GC
- `profiles/system/` — shared NixOS profiles layered onto every host:
  - `base.nix` — Nix, boot, locale, networking, users, secrets, Tailscale, CLI packages (all hosts)
  - `desktop.nix` — audio, desktop session, Stylix, desktop packages (`laptop`, `desktop`)
  - `laptop.nix` — TLP/Upower/fwupd, Bluetooth, wifi (`laptop`)
  - `server.nix` — headless boot/plymouth/kernel/man-cache defaults (`server`)
- `profiles/home/` — Home Manager profiles (imported by the hosts):
  - `cli.nix` — zsh/starship/git/tmux/direnv + `nr` (safe on headless hosts)
  - `dev.nix` — Nixvim, `llm`, `pi-coding-agent` + LSPs/formatters
  - `desktop.nix` — Hyprland, Noctalia, Mako, Foot, Mew, LibreWolf, Nixcord, Emacs, Zed, Voxtype, fonts
- `modules/system/` — NixOS modules (boot, desktop, `llama-server.nix` for local GGUF router in `/var/lib/models`, `actual.nix` for the Actual Budget server, `nginx.nix` for the reverse proxy + `*.home.trey.computer` ACME cert, `opencode.nix` for declarative OpenCode V2 config + dynamic llama.cpp model discovery in `/etc/opencode`, `stylix.nix`, etc.)
- `modules/home/` — individual Home Manager modules (Hyprland, Noctalia, Mako, Foot, Zsh, Tmux, Nixvim, Emacs, Zed, LibreWolf, `pi-coding-agent`, `llm`)
- `archive/` — old/retired modules kept for reference
- `packages/` — custom derivations
- `secrets/` — `sops-nix` encrypted YAML files (see `SECRETS.md`)

## Local LLM (`modules/system/llama-server.nix`)

`llama-server` runs at `127.0.0.1:8080`, SearXNG at `127.0.0.1:8888`. On the laptop it runs as a user service; on the headless `server` it runs as a system service:
- Drop GGUF models into `/var/lib/models` (or HuggingFace cache in `/var/lib/models/hf/hub`, writable by the `models` group).
- Models load on demand and unload after 5 minutes idle (`--sleep-idle-seconds 300`).
- Context is set to 32K with `q8_0` KV cache (`--ctx-size 32768 -ctk q8_0 -ctv q8_0`).
