{
  config,
  pkgs,
  lib,
  inputs,
  ...
}:
let
  NVIM_MCP_PKG = inputs.nvim-mcp.packages.${pkgs.system}.default;
in
{
  programs = {
    # Centralized MCP configurations
    mcp = {
      enable = true;
      servers = {

        context7 = {
          # Reference the natively packaged binary
          command = "${pkgs.context7-mcp}/bin/context7-mcp";
          args = [
            "--api-key"
            "$CONTEXT7_API_KEY" # Pulls safely from your shell environment variables
          ];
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

    # Hermes Agent (Nous Research) — provides the `hermes` CLI
    hermes-agent = {
      enable = true;
      desktop.enable = true; # Hermes Desktop (Electron) + app launcher entry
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

  # Hermes Agent backend/config — OpenRouter as the model provider.
  # The API key lives outside the repo in ~/.config/hermes/env (chmod 600):
  #   OPENROUTER_API_KEY=sk-or-...
  services.hermes-agent = {
    enable = true;
    settings.model = {
      provider = "openrouter";
      default = "z-ai/glm-5.2";
    };
    environmentFiles = [ "${config.home.homeDirectory}/.config/hermes/env" ];
  };

  services.voxtype = {
    enable = true;
    package = pkgs.voxtype-vulkan; # AMD GPU -> Vulkan-accelerated whisper
    # Puts wtype + wl-clipboard on the service PATH for typing into Wayland apps
    wayland.display = "wayland-0";
    settings = {
      # Use compositor keybindings (see mangowm.nix) instead of the evdev hotkey,
      # which would require membership in the `input` group.
      hotkey.enabled = false;
      # The nixpkgs build ships no working OSD frontend (no gtk4, no quickshell QML)
      osd.enabled = false;
      output = {
        mode = "type";
        fallback_to_clipboard = true;
      };
      whisper = {
        model = "base.en";
        language = "en";
      };
    };
  };
}
