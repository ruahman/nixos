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

# list the flake's direct inputs with their locked revision and date (from flake.lock)
inputs:
  #!/usr/bin/env bash
  set -euo pipefail
  {
    printf 'INPUT\tSOURCE\tREV\tUPDATED\n'
    {{just_executable()}} _inputs-tsv | while IFS=$'\t' read -r name src fetch ref rev ts || [ -n "$name" ]; do
      if [ "$ts" = 0 ]; then when=-; else when=$(date -d "@$ts" +%F); fi
      printf '%s\t%s\t%s\t%s\n' "$name" "$src" "${rev:0:7}" "$when"
    done
  } | column -t -s $'\t'

# list only the inputs whose upstream branch has moved past the locked revision
outdated:
  #!/usr/bin/env bash
  set -euo pipefail
  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  # one `git ls-remote` per input, all in parallel
  while IFS=$'\t' read -r name src fetch ref rev ts || [ -n "$name" ]; do
    [ "$fetch" = - ] && continue
    (
      latest=$(GIT_TERMINAL_PROMPT=0 git ls-remote "$fetch" "$ref" 2>/dev/null | head -1 | cut -f1)
      printf '%s\t%s\t%s\t%s\t%s\n' "$name" "$src" "$rev" "$ts" "${latest:-?}" > "$tmp/$name"
    ) &
  done < <({{just_executable()}} _inputs-tsv)
  wait
  rows=$(cat "$tmp"/* 2>/dev/null | sort | while IFS=$'\t' read -r name src rev ts latest; do
    [ "$latest" = "$rev" ] && continue
    when=$(date -d "@$ts" +%F)
    [ "$latest" = "?" ] && latest="(unreachable)" || latest=${latest:0:7}
    printf '%s\t%s\t%s (%s)\t%s\n' "$name" "$src" "${rev:0:7}" "$when" "$latest"
  done)
  if [ -z "$rows" ]; then echo "All flake inputs are up to date."; exit 0; fi
  { printf 'INPUT\tSOURCE\tLOCKED\tLATEST\n'; printf '%s\n' "$rows"; } | column -t -s $'\t'
  echo
  echo "Update one with: nix flake update <input>   (or all: just update)"

# helper: one TSV line per direct input from flake.lock:
#   name, source, git fetch url (or -), ref to check (or HEAD), locked rev, lastModified
_inputs-tsv:
  #!/usr/bin/env bash
  set -euo pipefail
  expr='
    let
      lock = builtins.fromJSON (builtins.readFile ./flake.lock);
      root = lock.nodes.${lock.root};
      line = name:
        let n = root.inputs.${name}; in
        if builtins.isList n then "${name}\tfollows ${builtins.concatStringsSep "/" n}\t-\t-\t-\t0"
        else
          let
            node = lock.nodes.${n};
            o = node.original;
            l = node.locked;
            ref = o.ref or "HEAD";
            src =
              if o.type == "github" then "github:${o.owner}/${o.repo}${if o ? ref then "/${o.ref}" else ""}"
              else o.url or o.path or o.type;
            fetch =
              if o.type == "github" then "https://github.com/${o.owner}/${o.repo}"
              else if o.type == "git" then o.url
              else "-";
          in "${name}\t${src}\t${fetch}\t${ref}\t${l.rev or "-"}\t${toString (l.lastModified or 0)}";
    in builtins.concatStringsSep "\n" (map line (builtins.attrNames root.inputs))
  '
  nix eval --raw --impure --expr "$expr"
