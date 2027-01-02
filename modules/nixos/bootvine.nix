# bootvine: live tree of systemd jobs on the boot console (initrd, stage 2 and shutdown).
#
# Taken from bootvine's own flake (the `bootvine` input in flake.nix): its NixOS module and its
# package, which is compiled on this machine with the Rust toolchain the project pins. No binary
# cache is used for it.
#
# nixpkgs is about to ship a services.bootvine module of its own. When it does, declaring the same
# options twice is an error, so at that point delete the `bootvine` input and the import below and
# use nixpkgs' module and package.
#
# It sits in the boot path and shows the LUKS passphrase prompt, so test with `nh os test`
# first (it does not change the boot menu) and keep the previous generation selectable.
{ inputs, ... }:

{
  imports = [ inputs.bootvine.nixosModules.bootvine ];

  # The systemd-based initrd is the only kind this nixpkgs still has, so there is nothing to set
  # for it (the boot.initrd.systemd.enable option no longer exists).
  services.bootvine.enable = true;

  # Colours are set by role (running, finished, failed, emphasis, ...), each pointing at one of the
  # console's 16 colour slots (0-15); bootvine 0.7 reads nothing else. Stylix fills those 16 slots
  # from the system palette (modules/nixos/stylix.nix), which Noctalia makes from the wallpaper, so
  # slot 4, "blue", is the desktop's accent and follows the wallpaper at every `nrs`. bootvine
  # draws running units in slot 3 (yellow) and the passphrase popup and running unit names in
  # slot 15 (white); these make them the accent like everything else, while finished (green) and
  # failed (red) keep their meaning. `bootvine defaults` lists every role with its default slot.
  services.bootvine.settings.colors = {
    running = 4;
    emphasis = 4;
  };
}
