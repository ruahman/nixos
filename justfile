build:
  nixos-rebuild switch --flake .

emacs-restart:
  systemctl --user restart emacs

update: update-sst && archive
  nix flake update

archive:
  nix flake archive

# bump sst.nix to the latest SST release (version + hash)
update-sst:
  #!/usr/bin/env bash
  set -euo pipefail
  tag=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/anomalyco/sst/releases/latest | sed 's|.*/tag/||')
  version=${tag#v}
  current=$(sed -n 's/^  version = "\(.*\)";/\1/p' sst.nix)
  if [ "$version" = "$current" ]; then echo "sst is already at $current"; exit 0; fi
  url="https://github.com/anomalyco/sst/releases/download/v${version}/sst-linux-x86_64.tar.gz"
  hash=$(nix store prefetch-file --json --unpack "$url" | grep -o 'sha256-[^"]*')
  sed -i -e "s|^  version = \".*\";|  version = \"${version}\";|" \
         -e "s|^    hash = \".*\";|    hash = \"${hash}\";|" sst.nix
  echo "sst: $current -> $version ($hash)"
