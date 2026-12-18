#!/usr/bin/env bash
# Writes modules/nixos/stylix-scheme.json: Stylix's base16 colours, made by Noctalia's own palette
# generator from Stylix's wallpaper (stylix.image), so everything Stylix themes matches what
# Noctalia makes from the same picture. Same generator and settings as the running shell
# (home/noctalia.nix: "m3-content", standard terminal colours, dark) and the same colour roles as
# Neovim's live palette (home/noctalia-templates/nvim-palette.lua).
#
# Run it (`stylix-scheme` in the devenv) after changing the wallpaper in modules/nixos/stylix.nix
# or after a flake update that changes Noctalia, and commit the result. CI runs it too and fails
# if the committed file differs. The file is committed instead of generated during the build:
# reading a build result while evaluating would need a build before CI's evaluation step.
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
