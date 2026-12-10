build:
  nixos-rebuild switch --flake .

update:
  nix flake update

archive:
  nix flake archive
