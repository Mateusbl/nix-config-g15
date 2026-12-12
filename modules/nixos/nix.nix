# Nix daemon settings, flake registry pinning, garbage collection, nh.
{ inputs, username, ... }:

{
  nixpkgs.config.allowUnfree = true;

  nix = {
    registry.nixpkgs.flake = inputs.nixpkgs;
    nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      # Never silently accept `nixConfig` (extra substituters / keys) from a flake.
      # This is what keeps third-party binary caches such as a project's Cachix out.
      accept-flake-config = false;

      # Only admin users (group wheel) may talk to the Nix daemon, i.e. build or add things to the
      # store. Root is always allowed.
      allowed-users = [ "@wheel" ];

      # Limit how much is compiled at once. By default Nix runs one build per CPU thread, each also
      # using every thread; with Noctalia, its greeter, Umbriel and Luciole (C++, over 1 GB per
      # compiler) and bootvine (Rust) all compiled here, that is more than 16 GB of RAM and the
      # build gets OOM-killed. 2 packages at once x 6 threads each = at most ~12 compilers.
      # Slower, but the build finishes and the desktop stays usable.
      max-jobs = 2;
      cores = 6;

      # To add a cache on purpose, use `extra-substituters` + `extra-trusted-public-keys`
      # here, never via a flake's own nixConfig.
    };
    optimise = {
      automatic = true;
      dates = [ "weekly" ];
    };

    # Builds (bootvine is compiled here, and so is anything not on cache.nixos.org) only get CPU
    # and disk time nothing else wants, so the desktop stays responsive during `nh os switch`.
    daemonCPUSchedPolicy = "idle";
    daemonIOSchedClass = "idle";
  };

  # nh (Nix Helper). Path is case-sensitive.
  programs.nh = {
    enable = true;
    flake = "/home/${username}/Code/nix-config";
    clean = {
      enable = true;
      extraArgs = "--keep-since 4d --keep 3";
    };
  };
}
