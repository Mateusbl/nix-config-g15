# Luciole, the file manager (from the Noctalia project; native, no GTK or Qt). It is also every
# app's open/save dialog: the system registers it as the file-chooser portal
# (modules/nixos/desktop.nix), so Firefox's "Save as" opens a Luciole window.
#
# Mod+E opens it (home/umbriel.nix). Drives in the sidebar mount and eject through udisks; archives
# open like folders; preferences are in its Settings, saved to ~/.config/luciole/settings.toml.
# Colours come from Noctalia's Luciole template (home/noctalia.nix), so they follow the palette.
{ inputs, pkgs, ... }:

{
  imports = [ inputs.luciole.homeModules.default ];

  # The module comes from Luciole's flake; the program is the release packaged in nixpkgs
  # (ready-built on cache.nixos.org). No settings: Luciole's defaults, changed in its Settings window.
  programs.luciole = {
    enable = true;
    package = pkgs.luciole;
  };

  # Viewers files open with (double-click in Luciole, or `xdg-open`).
  home.packages = with pkgs; [
    imv # images
    mpv # audio and video
    # PDF viewer in the terminal: pages drawn as images (kitty graphics, native in Ghostty).
    # `q` quits, arrows / `j` `k` turn pages, `/` searches.
    tdf
  ];

  # Default apps for xdg-open. text/plain -> Neovim and the PDF viewer's desktop entry are in
  # home/session.nix.
  xdg.mimeApps.defaultApplications =
    let
      imv = "imv.desktop";
      mpv = "mpv.desktop";
    in
    {
      "inode/directory" = "dev.noctalia.luciole.desktop";
      "image/png" = imv;
      "image/jpeg" = imv;
      "image/gif" = imv;
      "image/webp" = imv;
      "image/bmp" = imv;
      "image/tiff" = imv;
      "image/svg+xml" = imv;
      "video/mp4" = mpv;
      "video/x-matroska" = mpv;
      "video/webm" = mpv;
      "video/quicktime" = mpv;
      "video/x-msvideo" = mpv;
      "audio/mpeg" = mpv;
      "audio/flac" = mpv;
      "audio/ogg" = mpv;
      "audio/x-wav" = mpv;
      "audio/mp4" = mpv;
      "application/pdf" = "tdf-ghostty.desktop"; # home/session.nix
    };
}
