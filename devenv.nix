# The tools for working on this repo, loaded by direnv (.envrc) when you enter the directory;
# Neovim starts its project tools inside this environment too (lua/devshell.nix). Neovim ships nil
# and nixfmt itself; these are for the shell, scripts and anything else run here.
{ pkgs, ... }:

{
  # No devenv binary cache: cache.nixos.org is the only one this machine uses (README "Binary caches").
  cachix.enable = false;

  packages = with pkgs; [
    # Nix: the formatter CI checks with, and nil (also inside Neovim) for `nil diagnostics`.
    nil
    nixfmt
    # Secrets (modules/nixos/sops.nix, secrets/): `sops secrets/secrets.yaml` edits them.
    sops
    age
    # The CI workflow and the shell scripts in scripts/.
    actionlint
    shellcheck
  ];

  # `nix-fmt`: format every tracked .nix file, the same check CI runs (`nix fmt`, i.e. nixfmt).
  scripts.nix-fmt.exec = ''
    git ls-files -z '*.nix' | xargs -0 nixfmt "$@"
  '';
  # `flake-check`: evaluate the flake and the whole system without building, like CI's second step.
  scripts.flake-check.exec = ''
    nix flake check --no-build "$@"
  '';
  # `stylix-scheme`: regenerate Stylix's colours from the wallpaper with Noctalia's generator
  # (scripts/stylix-scheme.sh); run it after changing the wallpaper, then commit the result.
  scripts.stylix-scheme.exec = ''
    ./scripts/stylix-scheme.sh
  '';
}
