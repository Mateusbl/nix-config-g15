# Settings for the throwaway reinstall test in a VM (README: "Test a reinstall in a VM").
#
# `nix run .#nixosConfigurations.g15.config.system.build.vmWithDisko` partitions virtual disks
# exactly like hosts/g15/disko.nix (LUKS, btrfs subvolumes, swap) and boots this system on them.
# Everything below is inside `virtualisation.vmVariantWithDisko`, disko's copy of the system for
# that VM, so none of it reaches the real laptop.
{ lib, username, ... }:

{
  virtualisation.vmVariantWithDisko = {
    # disko's default image is 2 GiB, too small for the 1 GiB boot partition plus RAM-sized swap.
    # The image is sparse: it only takes the space actually written.
    disko.devices.disk.main.imageSize = "32G";

    # The default (1 GiB, one core) is too little for the desktop.
    virtualisation = {
      memorySize = 4096;
      cores = 4;
    };

    # The real password is set with `passwd` and lives only on the laptop, so the VM user gets a
    # known test password. (The disk passphrase in the VM is disko's test one: `disko`.)
    users.users.${username}.initialPassword = "test";

    # The VM has no age key (/var/lib/sops-nix/key.txt), so the SSH key cannot be decrypted
    # there. No secrets declared = sops-nix stays off instead of failing at boot.
    sops.secrets = lib.mkForce { };
  };
}
