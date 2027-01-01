# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

Apply system changes:
```
sudo nixos-rebuild switch --flake .#nixos
```

Update all flake inputs:
```
nix flake update
```

Update a single input:
```
nix flake update <input-name>
```

Shortcuts are in the `justfile`: `just build` (apply), `just update` (update all inputs), `just inputs` (list locked inputs) and `just outdated` (list inputs with newer upstream revisions).

## Architecture

Single-file NixOS configuration using Flakes. All system configuration lives in `configuration.nix`; `flake.nix` wires together inputs and passes overlays into nixpkgs.

### Flake Inputs

| Input | Purpose |
|-------|---------|
| nixpkgs (nixos-unstable) | Core packages |
| nixos-wsl | WSL integration |
| zig-overlay | Pinned Zig version |
| rust-overlay | Pinned Rust version |
| go-overlay | Pinned Go version |
| claude-code-nix | Claude Code integration |
| home-manager | User configuration (`home.nix`) |
| nixvim | Neovim configured through Nix |
| nvim-mcp | MCP server for Neovim (`agents.nix`) |
| hermes-agent | Hermes Agent home-manager module (disabled in `agents.nix`) |
| nix-openclaw | OpenClaw home-manager module and overlay (disabled in `agents.nix`) |

### Editors (git submodules)

Neovim and Emacs are shared with the `main` branch through submodules, each tracking the `nixos` branch of its repo:

- `neovim/home.nix`: user config, imported by `home.nix`
- `neovim/root.nix`: system-wide/root config, imported by `configuration.nix`
- `emacs/emacs.nix` and `emacs/init.el`: Emacs, its packages and daemon, imported by `home.nix`

After a fresh clone, run `git submodule update --init`. To pull newer editor configs, run `git submodule update --remote`.

### AI Agents

`agents.nix` (imported by `home.nix`, adapted from `main`) configures the shared MCP servers, Claude Code with its skills from `skills/`, GitHub Copilot CLI (`copilot`), OpenAI Codex CLI (`codex`), and pi for the `nixos` user. Root only gets the plain `claude-code` package from `configuration.nix`. To use the neovim MCP server, start Neovim with the `nvim-mcp` alias and have the agent connect to `/tmp/nvim` (it is not auto-discovered).

### Local LLMs

`ollama.nix` (imported by `configuration.nix`, adapted from `main`) runs Ollama on `127.0.0.1:11434` on the CPU and pulls the listed models in the background.

### Version Pinning Pattern

Language versions are pinned at the top of `configuration.nix`:
```nix
let
  rust-version = "1.92.0";
  zig-version  = "0.15.2";
  go-version   = "1.25.5";
in
```

To change a language version, update the variable here and run `nixos-rebuild switch`.

### WSL-Specific Settings

`wsl.enable = true` and `wsl.defaultUser = "nixos"` are set in `configuration.nix`. The `nix-ld` option is enabled for running unpatched Linux binaries.
