# Umbriel (the compositor), portals, removable drives. (The login screen is
# modules/nixos/greeter.nix; Umbriel's settings are home/umbriel.nix.)
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  # The module comes from Umbriel's flake; the programs come from nixpkgs (below).
  imports = [ inputs.umbriel.nixosModules.default ];

  # Login screen: greetd runs noctalia-greeter (modules/nixos/greeter.nix), which lists the
  # installed sessions. Ctrl+Alt+F2 still gives a plain text login.

  # Umbriel, from the Noctalia project: a wlroots compositor written in C++ (no GTK, no Qt).
  # The module installs it, registers the "Umbriel" session for the login screen, and installs
  # its systemd user units: the session runs as umbriel.service, which starts
  # graphical-session.target and with it Noctalia (home/noctalia.nix) and the other session
  # services. Logging out stops them again.
  programs.umbriel = {
    enable = true;
    # The released versions packaged in nixpkgs, downloaded ready-built from cache.nixos.org,
    # instead of the flake's own build of its latest commit (compiled on this machine). Same for
    # the rest of the Noctalia stack: Noctalia, the login screen and Luciole.
    package = pkgs.umbriel;
    portalPackage = pkgs.xdg-desktop-portal-umbriel;
  };

  # Electron apps run natively on Wayland instead of XWayland
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Portals: how apps ask the desktop for a screenshot, a screen share, a secret or a file.
  # No GTK portal: the Umbriel module always adds it, so the list is forced to exactly these:
  #   umbriel      screenshots, screen sharing, global shortcuts (its share picker is native)
  #   luciole      open/save dialogs (Luciole, the file manager, home/luciole.nix)
  #   oo7-portal   secrets for sandboxed apps (modules/nixos/secrets.nix)
  xdg.portal.extraPortals = lib.mkForce [
    config.programs.umbriel.portalPackage
    pkgs.luciole
    pkgs.oo7-portal
  ];
  # Which portal answers which request, in the Umbriel session (XDG_CURRENT_DESKTOP=umbriel).
  # This file replaces the portal's own umbriel-portals.conf ("umbriel;gtk"), so everything is
  # named here, without gtk. The Secret line is in modules/nixos/secrets.nix.
  xdg.portal.config.umbriel = {
    default = [ "umbriel" ];
    "org.freedesktop.impl.portal.FileChooser" = [ "luciole" ];
  };

  # Removable drives: Luciole's sidebar mounts and ejects them through udisks.
  services.udisks2.enable = true;
  # dconf is a small settings store, not a GUI. home-manager writes the GTK theme settings there
  # for the two GTK programs that stay (Ghostty, Firefox).
  programs.dconf.enable = true;
}
