# The tools for editing this repo, loaded by direnv (.envrc) when you enter the directory, and by
# editors that read direnv: Zed (.zed/settings.json) and Neovim (lua/devshell.nix).
# Neovim already ships nil and nixfmt itself; Zed has no tools of its own, so they come from here.
{ pkgs, ... }:

{
  # No devenv binary cache: cache.nixos.org is the only one this machine uses (README "Binary caches").
  cachix.enable = false;

  packages = with pkgs; [
    # Nix: two language servers (Zed uses nixd, which also knows this flake's NixOS and
    # home-manager options; nil is the lighter fallback) and the formatter CI checks with.
    nixd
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
}
