{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # so that all other inputs use the same version of nixpkgs in order to avoid duplication
    nixos-wsl = {
	    url = "github:nix-community/NixOS-WSL";
	    inputs.nixpkgs.follows = "nixpkgs";
    };
    zig-overlay = {
	    url = "github:mitchellh/zig-overlay";
	    inputs.nixpkgs.follows = "nixpkgs";
    };
    rust-overlay = {
        url = "github:oxalica/rust-overlay";
	      inputs.nixpkgs.follows = "nixpkgs";
    };
    go-overlay = {
        url = "github:purpleclay/go-overlay";
	      inputs.nixpkgs.follows = "nixpkgs";
    };
    nub-overlay = {
        url = "github:alleneubank/nub-overlay";
	      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code-nix = {
      url = "github:sadjow/claude-code-nix";
	    inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # AI agents (used by agents.nix)
    nvim-mcp = {
      url = "github:linw1995/nvim-mcp";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
      inputs.home-manager.follows = "home-manager";
    };
    nix-openclaw = {
      url = "github:openclaw/nix-openclaw";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # make Nix include the neovim/ and emacs/ git submodules
    self.submodules = true;
  };

  outputs = { self, nixpkgs, nixos-wsl, zig-overlay, rust-overlay, go-overlay, nub-overlay, claude-code-nix, home-manager, nixvim, ... }@inputs: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        nixos-wsl.nixosModules.default
        ./configuration.nix
        nixvim.nixosModules.nixvim
        home-manager.nixosModules.home-manager
        {
          home-manager.backupFileExtension = "backup"; # keep files home-manager replaces
          home-manager.extraSpecialArgs = { inherit inputs; };
          home-manager.sharedModules = [
            nixvim.homeModules.nixvim
            inputs.hermes-agent.homeManagerModules.default
            inputs.nix-openclaw.homeManagerModules.openclaw
          ];
          nixpkgs.overlays = [ 
            zig-overlay.overlays.default 
            rust-overlay.overlays.default
            go-overlay.overlays.default
            nub-overlay.overlays.default
            claude-code-nix.overlays.default
            inputs.nix-openclaw.overlays.default
          ];
        }
      ];
    };
  };
}
