build:
  nixos-rebuild switch --flake .

emacs-restart:
  systemctl --user restart emacs

update:
  nix flake update

archive:
  nix flake archive
