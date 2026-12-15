# Nix: the nixd language server and nixfmt. Both are editor-owned (installed with Neovim).
#
# nixd instead of nil: besides errors, go-to-definition and rename, it evaluates this repo's flake
# so it can complete and document package names from the locked nixpkgs and every NixOS and
# home-manager option of this machine (`services.`, `programs.nixvim.`, ...), in any Nix file.
# The flake is the one nh rebuilds from (programs.nh.flake in modules/nixos/nix.nix). The first
# completion after Neovim starts is slow while nixd evaluates it; if the flake has an error, only
# the option completion stops working.
{ osConfig, pkgs, ... }:

let
  flake = ''(builtins.getFlake "${osConfig.programs.nh.flake}")'';
in
{
  programs.nixvim = {
    plugins.lsp.servers.nixd = {
      enable = true;
      settings = {
        nixpkgs.expr = "import ${flake}.inputs.nixpkgs { }";
        options = {
          nixos.expr = "${flake}.nixosConfigurations.g15.options";
          home-manager.expr = "${flake}.nixosConfigurations.g15.options.home-manager.users.type.getSubOptions [ ]";
        };
      };
    };
    plugins.conform-nvim.settings.formatters_by_ft.nix = [ "nixfmt" ];
    extraPackages = [ pkgs.nixfmt ];
  };
}
