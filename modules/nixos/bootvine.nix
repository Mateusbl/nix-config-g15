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

  # Colours have two layers: each part of the screen names a meaning (running, done, failed,
  # highlight, ...), and console-palette turns each meaning into one of the console's 16 colours.
  # Stylix sets those 16 from the system palette (modules/nixos/stylix.nix), so "blue" is the
  # desktop's accent. bootvine draws "running" and "highlight" (the current stage, the passphrase
  # popup) in yellow; these make them blue like everything else, while green (done) and red
  # (failed) keep their meaning. ([palette] would only matter on a truecolor console such as
  # kmscon, which this machine doesn't use.)
  services.bootvine.settings.console-palette = {
    running = "blue";
    highlight = "blue";
  };
}
