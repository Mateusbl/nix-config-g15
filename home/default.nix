# Home Manager entry point. username/homeDirectory come from the NixOS home-manager module.
{
  imports = [
    ./shell.nix
    ./git.nix
    ./cli.nix
    ./session.nix
    ./lock-idle.nix
    ./bar.nix
    ./launcher.nix
    ./hyprland.nix
    ./editor/neovim # nixvim, split into one file per topic
    ./yazi.nix
    ./jujutsu.nix
    ./desktop-scripts.nix
    ./desktop-extras.nix
    ./battery-warning.nix
    ./failed-units.nix
    ./editor/zed.nix
  ];

  # The release this home was first set up with; same rule and value as system.stateVersion
  # (hosts/g15/default.nix): set at install time, never changed afterwards.
  home.stateVersion = "26.11";
}
