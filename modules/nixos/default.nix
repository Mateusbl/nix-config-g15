{
  imports = [
    ./base.nix
    ./boot.nix
    ./bootvine.nix
    ./storage.nix
    ./snapshots.nix
    ./nix.nix
    ./nvidia.nix
    ./power-sleep.nix
    ./oom.nix
    ./performance.nix
    ./audio-bluetooth.nix
    ./desktop.nix
    ./greeter.nix # login screen: noctalia-greeter
    ./podman.nix
    ./stylix.nix
    ./users.nix
    ./secrets.nix
    ./hardening.nix
    ./sops.nix
    ./vm-test.nix
    ./gaming.nix
  ];
}
