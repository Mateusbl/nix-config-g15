{
  description = "Dell G15 5511 NixOS Flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Neovim configuration framework used by home/editor/neovim.
    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative partitioning (hosts/<host>/disko.nix)
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Live systemd job tree on the boot console (modules/nixos/bootvine.nix). Built on this
    # machine from source. The flake's own Cachix is never used: Nix only honours the `nixConfig`
    # of the top-level flake, and `accept-flake-config = false` in modules/nixos/nix.nix blocks it
    # anyway. Delete this input once nixpkgs ships services.bootvine.
    bootvine = {
      url = "git+https://codeberg.org/wvhulle/bootvine";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Secure Boot for systemd-boot (modules/nixos/boot.nix). Not in nixpkgs. Pinned to a release
    # and compiled on this machine; its Cachix is never used (same reason as bootvine above).
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
      # Only used for lanzaboote's own development (git hooks); dropping it keeps the lock smaller.
      inputs.pre-commit.follows = "";
    };

    # Encrypted secrets in the repo (modules/nixos/sops.nix): decrypted at boot with an age key
    # kept outside git. Built on this machine like the inputs above; no Cachix.
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The Noctalia project's flakes (allowed by the owner), used only for their modules: the
    # programs themselves are the releases packaged in nixpkgs, downloaded ready-built from
    # cache.nixos.org (each module's `package` is set to `pkgs.<name>`), so nothing here is
    # compiled on this machine and no Cachix is used. The flakes still follow our nixpkgs and are
    # pinned in flake.lock like the others.
    #
    # Noctalia, the desktop shell (home/noctalia.nix): bar, notifications, launcher, lock screen,
    # wallpaper, OSD, clipboard, session menu.
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia's login screen for greetd (modules/nixos/greeter.nix).
    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Umbriel, the Wayland compositor (modules/nixos/desktop.nix, home/umbriel.nix), and its
    # portal for screenshots, screen sharing and global shortcuts. The portal's flake is listed
    # here only so Umbriel's flake follows our pin of it instead of carrying its own.
    umbriel = {
      url = "github:noctalia-dev/umbriel";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.xdg-desktop-portal-umbriel.follows = "xdg-desktop-portal-umbriel";
    };
    xdg-desktop-portal-umbriel = {
      url = "github:noctalia-dev/xdg-desktop-portal-umbriel";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Luciole, the file manager and the apps' open/save dialog (home/luciole.nix).
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia's official plugins (home/noctalia.nix uses Wallhaven from it). Plain files, not a
    # flake. Pinned here so Noctalia reads them read-only from the Nix store and never fetches or
    # updates plugins by itself; `nix flake update noctalia-plugins` updates them.
    noctalia-plugins = {
      url = "github:noctalia-dev/official-plugins";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixos-hardware,
      home-manager,
      stylix,
      nixvim,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      username = "mateus";

      # One entry per machine: attribute name = directory under hosts/.
      # The attribute name (g15) is what `--flake .#g15` and `nh os ... -H g15` select; `hostname`
      # is only the machine's network name. nh picks the output by hostname unless -H is given.
      mkHost =
        { dir, hostname }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit
              inputs
              self
              username
              hostname
              ;
          };
          modules = [
            ./hosts/${dir}

            # Hardware profiles (there is no dell-g15-5511 module in nixos-hardware). The CPU one is
            # the TigerLake profile (11th-gen Intel), which nixos-hardware ships but does not list
            # as a named module, so it is imported by path. It extends the generic Intel profile.
            "${nixos-hardware}/common/cpu/intel/tiger-lake"
            nixos-hardware.nixosModules.common-gpu-nvidia
            nixos-hardware.nixosModules.common-pc-laptop
            nixos-hardware.nixosModules.common-pc-laptop-ssd

            stylix.nixosModules.stylix
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";
                extraSpecialArgs = { inherit inputs username; };
                sharedModules = [ nixvim.homeModules.nixvim ];
                users.${username} = import ./home;
              };
            }
          ];
        };
    in
    {
      # Enables `nix fmt` across the repository
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt;

      nixosConfigurations = {
        # Keep the hostname "nixos" for now so the running system still matches.
        # To rename the machine, change it here, then the first switch needs:
        #   nh os switch -H g15
        g15 = mkHost {
          dir = "g15";
          hostname = "nixos";
        };
      };
    };
}
