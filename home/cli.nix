# Command-line tools (no GUI, no shell integration beyond what shell.nix sets up).
{ pkgs, ... }:

{
  programs.bat.enable = true;

  programs.btop = {
    enable = true;
    settings.vim_keys = true;
  };

  programs.ripgrep = {
    enable = true;
    arguments = [
      "--smart-case"
      "--hidden"
      "--glob=!.git/*"
    ];
  };

  programs.fd = {
    enable = true;
    hidden = true;
    ignores = [ ".git/" ];
  };

  home.packages = with pkgs; [
    jaq # jq-compatible JSON tool, faster and written in Rust (`jaq` instead of `jq`)
    dust
    duf
    sd
    tlrc
    xh
    tokei
    fastfetch
    devenv
    # Before `nrs` after `nix flake update`: how much of the new system is already built on
    # cache.nixos.org (the `forecast` alias, home/shell.nix). A low number means compiling here.
    nix-forecast
  ];
}
