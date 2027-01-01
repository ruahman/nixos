{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  NVIM_MCP_PKG = inputs.nvim-mcp.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  programs = {
    # Centralized MCP configurations
    mcp = {
      enable = true;
      servers = {

        context7 = {
          # Reference the natively packaged binary
          # (no API key: runs at context7's lower anonymous rate limits)
          command = "${pkgs.context7-mcp}/bin/context7-mcp";
        };

        neovim = {
          # Resolves directly to the stable /nix/store execution binary path
          command = lib.getExe NVIM_MCP_PKG;
          args = [
            "--connect"
            "auto"
          ];
          env = {
            # Path to your active Neovim session socket
            NVIM_SOCKET_PATH = "/tmp/nvim";
            ALLOW_SHELL_COMMANDS = "true";
          };
        };

        emacs = {
          # Bridges stdio to the socket opened by mcp-server.el in the emacs daemon
          command = "${pkgs.socat}/bin/socat";
          args = [
            "-"
            "UNIX-CONNECT:${config.home.homeDirectory}/.emacs.d/emacs-mcp-server.sock"
          ];
        };

        playwright = {
          # Use the native binary from nixpkgs instead of npx
          command = "${pkgs.playwright-mcp}/bin/playwright-mcp";
          args = [
            "--headless"
          ];
          env = {
            # Explicitly tell Playwright where to look for the system-patched browser binaries
            PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
            PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
          };
        };

        chrome-devtools = {
          command = "${pkgs.nodejs}/bin/npx";
          args = [
            "-y"
            "chrome-devtools-mcp@latest"
            "--headless"
            # no Chrome is installed on WSL, so point it at the nixpkgs chromium
            "--executablePath"
            (lib.getExe pkgs.chromium)
          ];
        };

      };
    };

    claude-code = {
      enable = true;
      package = pkgs.claude-code;
      enableMcpIntegration = true;
      skills = {
        herdr = builtins.readFile ./skills/herdr/skill.md;
      };
    };

    # GitHub Copilot CLI: provides `copilot`; sign in with /login on first run
    github-copilot-cli = {
      enable = true;
      enableMcpIntegration = true; # reuse programs.mcp.servers
      mutableSettings = true; # let the CLI save its own model/theme choices
      settings.autoUpdate = false; # version comes from nixpkgs
    };

    # OpenAI Codex CLI: provides `codex`; sign in with `codex login` on first run
    codex = {
      enable = true;
      enableMcpIntegration = true; # reuse programs.mcp.servers
      mutableSettings = true; # let the CLI save its own model/trust choices
      settings.check_for_update_on_startup = false; # version comes from nixpkgs
      skills = {
        herdr = builtins.readFile ./skills/herdr/skill.md;
      };
    };

    # Hermes Agent (Nous Research) — provides the `hermes` CLI
    hermes-agent = {
      enable = false; # disabled for now
      desktop.enable = false; # Hermes Desktop (Electron) + app launcher entry (disabled for now)
    };

    # OpenClaw — local AI assistant gateway (Home Manager module from nix-openclaw).
    # OpenRouter key in ~/.secrets/openclaw-env, one line OPENROUTER_API_KEY=sk-or-...
    # (the "KEY=" prefix is stripped, so keep the file to that single line).
    # Gateway token lives in ~/.secrets/openclaw-gateway (chmod 600, outside the repo).
    openclaw = {
      enable = false; # disabled for now
      environment.OPENROUTER_API_KEY = "${config.home.homeDirectory}/.secrets/openclaw-env";
      config = {
        secrets.providers.gateway = {
          source = "file";
          mode = "singleValue";
          path = "${config.home.homeDirectory}/.secrets/openclaw-gateway";
        };
        gateway = {
          mode = "local";
          auth.token = {
            source = "file";
            provider = "gateway";
            id = "value";
          };
        };
        agents.defaults.model.primary = "openrouter/z-ai/glm-5.2";

        # Telegram bot (token from @BotFather) in ~/.secrets/telegram-bot-token (chmod 600).
        # DM access via pairing: message the bot, then
        #   openclaw pairing list telegram && openclaw pairing approve telegram <CODE>
        channels.telegram = {
          enabled = true;
          tokenFile = "${config.home.homeDirectory}/.secrets/telegram-bot-token";
          dmPolicy = "pairing";
          groups."*".requireMention = true;
        };
      };
    };

    pi-coding-agent = {
      enable = true;
      settings.packages = [
        "npm:pi-permission-system"
        "npm:pi-web-access"
        "npm:pi-plan-mode"
        "npm:pi-subagents"
        "npm:pi-mcp-extension"
      ];
    };
  };

  # nix-openclaw's unit has no [Install] section; without this the gateway never starts.
  systemd.user.services.openclaw-gateway = lib.mkIf config.programs.openclaw.enable {
    Install.WantedBy = [ "default.target" ];
  };

  # Hermes Agent backend/config — OpenRouter as the model provider.
  # The API key lives outside the repo in ~/.secrets/hermes-env (chmod 600):
  #   OPENROUTER_API_KEY=sk-or-...
  #
  # Discord: the gateway service connects the bot. Its secrets live in
  # ~/.secrets/hermes-discord.env (chmod 600, outside the repo):
  #   DISCORD_BOT_TOKEN=...
  #   DISCORD_ALLOWED_USERS=<your Discord user ID>
  # The bot needs the Message Content Intent enabled in the Developer Portal.
  services.hermes-agent = {
    enable = false; # disabled for now
    gateway.enable = true;
    settings.model = {
      provider = "openrouter";
      default = "z-ai/glm-5.2";
    };
    # Short names for `/model <alias>` (same OpenRouter key as the default).
    # Writing notes are from a web search on 2026-12-31 (EQ-Bench Creative
    # Writing v3, Arena). Evidence is thin; test the models yourself.
    # The default, GLM-5.2, is the best-supported writer: top open-weight
    # model on EQ-Bench CW v3 by Elo (1745.8).
    settings.model_aliases = {
      # Writing: ~10th in Arena's creative-writing ranking (one blog).
      gemini = { provider = "openrouter"; model = "google/gemini-3.8-flash"; };
      # Writing: unscored; older V4 trails GLM. Good budget pick for bulk drafts.
      deepseek = { provider = "openrouter"; model = "deepseek/deepseek-v4.1-flash"; };
      # Writing: cheap pick; beats much larger models on EQ-Bench CW v3 rubric.
      gemma = { provider = "openrouter"; model = "google/gemma-4-31b-it"; };
      # Writing: second opinion to GLM. Older K2.6 has the top open-weight
      # EQ-Bench CW v3 rubric score (16.67); K3.1 Pro itself unscored.
      kimi = { provider = "openrouter"; model = "moonshotai/kimi-k3.1-pro"; };
      # Writing: not researched. 512k ctx, $0.03/$0.12 per 1M in/out (2026-12-31).
      solar = { provider = "openrouter"; model = "upstage/solar-mini-4-5"; };
      # Writing: not researched. 256k ctx, $0.30/$0.90 per 1M in/out (2026-12-31).
      ling = { provider = "openrouter"; model = "inclusionai/ling-3.2-flash"; };
    };
    environmentFiles = [
      "${config.home.homeDirectory}/.secrets/hermes-env"
      "${config.home.homeDirectory}/.secrets/hermes-discord.env"
    ];
  };
}
