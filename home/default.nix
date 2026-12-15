# Home Manager entry point. username/homeDirectory come from the NixOS home-manager module.
{
  imports = [
    ./shell.nix
    ./git.nix
    ./cli.nix
    ./session.nix
    ./noctalia.nix # the desktop shell: bar, notifications, launcher, lock, idle, wallpaper
    ./umbriel.nix # the compositor: keys, input, screens, window rules
    ./editor/neovim # nixvim, split into one file per topic
    ./editor/zed.nix # Zed, the second editor (Neovim stays the default)
    ./luciole.nix # file manager and open/save dialogs
    ./jujutsu.nix
    ./desktop-extras.nix
    ./failed-units.nix
  ];

  # The release this home was first set up with; same rule and value as system.stateVersion
  # (hosts/g15/default.nix): set at install time, never changed afterwards.
  home.stateVersion = "26.11";
}
