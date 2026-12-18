#!/usr/bin/env bash
# Writes modules/nixos/stylix-scheme.json from the first wallpaper (stylix.image), with Noctalia's
# palette generator and the same settings as the running shell (home/noctalia.nix: "m3-content",
# standard terminal colours, dark). Normally Noctalia writes that file itself at every wallpaper
# change; this is for going back to the first wallpaper's colours, or for a machine where
# Noctalia isn't running. `stylix-scheme` in the devenv runs it.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

sys='.#nixosConfigurations.g15'
noctalia=$(nix build --no-link --print-out-paths "$sys.config.home-manager.users.mateus.programs.noctalia.package")
image=$(nix eval --raw "$sys.config.stylix.image")

# Noctalia reads its own config and cache when present; empty ones keep the result the same on
# every machine.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" \
  "$noctalia/bin/noctalia" theme "$image" --scheme m3-content --terminal-colors standard --dark \
  -r "home/noctalia-templates/stylix-scheme.json:modules/nixos/stylix-scheme.json" >/dev/null
echo "wrote modules/nixos/stylix-scheme.json"
