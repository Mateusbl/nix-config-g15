# nix-config-g15

My NixOS flake for a **Dell G15 5511** (Intel TigerLake-H + NVIDIA RTX 3050 Mobile).

- **Desktop:** Hyprland (Lua config), greetd with the animated ctOS login and lock screen (Quickshell), Waybar (bar), mako (notifications), and the Hypr tools wherever one exists: hyprlauncher (launcher), hyprpwcenter (mixer), hyprpolkitagent, hyprshutdown, hypridle/hyprpaper, all on Hyprland's own toolkit (hyprtoolkit). Ghostty and LibreWolf. The only other GTK app is satty (screenshot editor); Bluetooth, Wi-Fi, file dialogs, the PDF viewer and text editing are terminal programs
- **Theme:** one ctOS look from boot to desktop, modelled on the ctOS login screen (`modules/nixos/stylix.nix`): pure black with Watch Dogs blue as the only accent, monochrome like ctOS' terminal theme (greys and blues for code; only errors, warnings and success keep red, yellow and green), JetBrains Mono everywhere, square corners and thin 1px frames, a ctOS-style Waybar (segments with thin dividers, the active workspace as a solid blue block), Papirus icons with cyan folders, the Bibata cursor, Terminus on the text console. The wallpaper is ctOS' own, recoloured to the palette at build time; bootvine, the login and lock screen and Hyprland's animations follow the same palette and style
- **Disks:** declared with [disko](https://github.com/nix-community/disko): LUKS + btrfs, plus encrypted swap used for hibernation
- **User environment:** home-manager as a NixOS module
- **Editor:** Neovim (nixvim) set up for Java/Spring, Python (Django, FastAPI) and TypeScript/React/Angular. Project toolchains come from each project's devenv

Rules for working on this repository (also for AI assistants) are in `CLAUDE.md`.

## Layout

```
flake.nix                      inputs + mkHost helper (one entry per machine)
flake.lock
hosts/
  g15/
    default.nix                host-specific bits: kernel modules, microcode, stateVersion
    disko.nix                  partition layout (replaces hardware-configuration.nix)
modules/nixos/                 shared system modules, one topic per file
  base.nix                     NetworkManager with iwd, locale, system packages
  boot.nix                     systemd-boot signed by lanzaboote (Secure Boot), latest kernel
  bootvine.nix                 live systemd boot screen (from bootvine's own flake)
  storage.nix                  btrfs auto-scrub
  snapshots.nix                daily btrfs snapshots of /home (btrbk)
  secrets.nix                  oo7 as the only Secret Service (+ PAM unlock, portal)
  sops.nix                     sops-nix: decrypts secrets/secrets.yaml at boot (the SSH key)
  vm-test.nix                  VM-only settings for the throwaway reinstall test (test password, RAM)
  hardening.nix                kernel and network settings that close small leaks
  lib/ctos-src.nix             the pinned ctOS source (login/lock screen and wallpaper)
  nix.nix                      nix settings, flake registry, GC, nh
  nvidia.nix                   PRIME offload (Intel iGPU + NVIDIA dGPU), open kernel modules
  power-sleep.nix              lid/power key, suspend-then-hibernate, power profile
  oom.nix                      earlyoom: kills a runaway process before the machine freezes
  performance.nix              sched_ext scheduler, zram memory tuning, BBR networking
  audio-bluetooth.nix          PipeWire, Bluetooth
  desktop.nix                  greetd (tuigreet as fallback login), Hyprland, portals, udisks
  ctos-greeter.nix             ctOS login screen: packaged from a pinned commit, coloured from the palette
  podman.nix                   rootless Podman with docker compat
  stylix.nix                   theme, fonts, opacity
  users.nix                    user account, zsh, sudo-rs
home/                          home-manager modules, one topic per file
  shell.nix  git.nix  cli.nix  session.nix  hyprland.nix
  lock-idle.nix                locking (ctOS lock screen, hyprlock as fallback) and idle behaviour (hypridle)
  bar.nix                      Waybar (bar) and mako (notifications)
  launcher.nix                 hyprlauncher, and the colours/fonts of every hyprtoolkit app
  lib/hyprland-bind.nix        helpers for Hyprland key bindings (used by hyprland.nix, desktop-extras.nix)
  editor/neovim/               nixvim, one file per topic (see the Editor section)
  yazi.nix                     Yazi file manager
  identity.nix                 name + email, shared by git.nix and jujutsu.nix
  jujutsu.nix                  jj (colocated with git), jjui, SSH agent
  desktop-scripts.nix          power menu, volume/brightness overlay, screenshots (+ editor), window/clipboard pickers
  desktop-extras.nix           optional: night light, colour picker, screen recorder
  battery-warning.nix          notification at 20% and 10% battery
  failed-units.nix             notification when system or user services failed to start
secrets/
  secrets.yaml                 encrypted secrets (sops + age), readable only with the age key
  age-key.txt.age              the age key itself, locked with a passphrase, for reinstalls
.sops.yaml                     which age key sops encrypts to
scripts/
  vm-restore-test.sh           run inside the VM test: restores the SSH key and checks it on GitHub
docs/                          Neovim docs, devshell contract, jj and oo7 notes, open questions
```

## Installation

Pick one of two paths, then turn on Secure Boot (C):

| | Path | Data on disk |
| --- | --- | --- |
| **A** | Switch the NixOS that is already on this laptop to this config | kept, nothing is reformatted |
| **B** | Install from the NixOS installer USB with disko | **erased** |
| **C** | Turn on Secure Boot (lanzaboote, your own keys), after A or B | kept |

Before you start, for both paths:

- Plug in the charger and have a working network connection. The first build downloads most
  packages from cache.nixos.org and compiles bootvine and lanzaboote locally, so allow some time.
- Have a backup of anything you cannot lose. Path A does not reformat, but it does change the
  boot path (bootvine shows the passphrase prompt).
- The flake output is called `g15`. Every command below names it as `.#g15`.

### A. On a NixOS install that already uses this disk layout (nothing is reformatted)

Use this to move an existing NixOS on this laptop to the current config, for example after
reinstalling it from path B. The config finds the disks by the partition labels `hosts/g15/disko.nix`
gives them; a machine partitioned some other way needs path B.

Keep the state version of that install: if it was installed with an older release than the
`26.11` in this config, change `system.stateVersion` (`hosts/g15/default.nix`) and
`home.stateVersion` (`home/default.nix`) back to that release before switching. It records what
the machine was installed with, so modules keep defaults that match the data already on disk.

1. Clone the repository where `nh` expects it (`programs.nh.flake` in `modules/nixos/nix.nix`):

   ```bash
   git clone https://github.com/mateusbl/nix-config-g15 ~/Code/nix-config
   ```

   ```bash
   cd ~/Code/nix-config
   ```

2. **Check the partition labels.** The list must show `disk-main-ESP`, `disk-main-swap` and
   `disk-main-root`:

   ```bash
   lsblk -o NAME,PARTLABEL,FSTYPE,SIZE,MOUNTPOINTS
   ```

   If they are missing, stop here and use path B: the new system would not find its disks.

3. **Try it without touching the boot menu.** `nh` is not installed yet, so `nix-shell` fetches it
   just for this command (the `NIX_CONFIG` part turns on flakes in case they are still off).
   `test` activates the new system until the next reboot, so a plain reboot brings the old one back:

   ```bash
   NIX_CONFIG="experimental-features = nix-command flakes" nix-shell -p nh --run "nh os test -H g15 ."
   ```

   `nh` shows which packages change and asks for your password itself. Without `nh`, the same
   step is `sudo nixos-rebuild test --flake .#g15`.

4. Log out and back in at the login screen, so the new session services start. Look around: the bar, the
   launcher (`SUPER+D`), a terminal, sound, Wi-Fi. Two quick checks for things you cannot see:

   ```bash
   systemctl --failed
   ```

   ```bash
   systemctl --user --failed
   ```

   Both should list 0 units.

5. **Make it permanent** (this adds the boot entry). The test system already contains `nh`, so
   the `nrs` alias works now; if it is not found yet, use the `nix-shell` form:

   ```bash
   nrs
   ```

   ```bash
   NIX_CONFIG="experimental-features = nix-command flakes" nix-shell -p nh --run "nh os switch -H g15 ."
   ```

   The boot screen and the passphrase prompt change with this step (bootvine).

6. Reboot once and confirm the passphrase prompt, login and hibernation work.

7. Turn on Secure Boot: [C. Turn on Secure Boot](#c-turn-on-secure-boot-after-path-a-or-b).

If something goes wrong:

- **After step 3:** reboot. Nothing was written to the boot menu, so the old system starts.
- **After step 5:** pick the previous generation in the systemd-boot menu, then make it the
  default again with `sudo nixos-rebuild switch --rollback`.

From here on, use the aliases in [Daily use](#daily-use).

### B. Fresh install from the installer USB

> **This erases the whole disk.** Copy off everything you want to keep first.

Every step from a blank USB stick to the finished desktop:

1. **Make the USB stick.** Download the *Graphical ISO image* (GNOME, 64-bit Intel/AMD) from
   <https://nixos.org/download>. It has a Wi-Fi menu and a terminal, which the steps below use.
   Find the stick's name with `lsblk`, then write the image to it (this erases the stick; replace
   both placeholders):

   ```bash
   sudo dd if=PATH-TO-THE.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```

2. **Boot it.** If Secure Boot is on, turn it off first (`F2` at the Dell logo → Boot
   Configuration): the installer is not signed with your keys. Then plug the stick in, power on,
   press `F12` at the Dell logo and pick the stick under *UEFI Boot*. Close the graphical
   installer window if it opens: it is not used.

3. **Network and terminal.** Connect to Wi-Fi from the menu in the top-right corner. Open the
   *Console* app. Check the connection:

   ```bash
   ping -c 3 nixos.org
   ```

4. **Get the repository.** The first command opens a shell that has `git` and `nom`
   (nix-output-monitor, which shows the install's build progress in step 7); stay in it until the
   end: the `system` variable of step 7 also lives only in this shell.

   ```bash
   nix-shell -p git nix-output-monitor
   ```

   ```bash
   git clone https://github.com/mateusbl/nix-config-g15
   ```

   ```bash
   cd nix-config-g15
   ```

   If the config has not been merged into the default branch yet, switch to its branch now with
   `git switch BRANCH-NAME`.

5. **Check the disk settings.** List the disks:

   ```bash
   lsblk -d -o NAME,SIZE,MODEL
   ```

   The internal SSD should be `nvme0n1`. If it has another name, change `device` in
   `hosts/g15/disko.nix` (`nano hosts/g15/disko.nix`).

   Then write this machine's RAM into the config. The swap partition is sized from it (RAM +
   2 GiB), so hibernation fits without reserving more disk than needed:

   ```bash
   sed -i "s/my.disk.ramGiB = [0-9]*;/my.disk.ramGiB = $(awk '/MemTotal/ {print int(($2 + 1048575) / 1048576)}' /proc/meminfo);/" hosts/g15/default.nix
   ```

   ```bash
   grep ramGiB hosts/g15/default.nix
   ```

   It should show the RAM in GiB, rounded up (16 for 16 GiB).

   Then the state version: the release of the installer ISO you booted. The config says
   `26.11`; if your ISO is a different release, put its version in both files:

   ```bash
   grep -n stateVersion hosts/g15/default.nix home/default.nix
   ```

   Commit these edits right away. Nix warns "Git tree is dirty" for every command run on a
   repository with uncommitted changes; after this commit, steps 6 and 7 run without warnings.
   The live USB has no git identity, so the commit is signed with a temporary one that step 11
   replaces with yours:

   ```bash
   git -c user.name=installer -c user.email=installer@localhost commit -am "g15: installed with disko"
   ```

6. **Partition, encrypt, format and mount.** This is the step that erases the disk. It asks you
   to choose a passphrase for the swap partition and then for the root partition. Use the same
   one for both, so the boot asks only once.

   ```bash
   sudo nix --experimental-features 'nix-command flakes' run github:nix-community/disko/latest -- --mode destroy,format,mount --flake .#g15
   ```

   Check the result: `/mnt`, `/mnt/boot`, `/mnt/home` and `/mnt/nix` must be listed.

   ```bash
   findmnt -R /mnt
   ```

7. **Install.** `nh` cannot install onto a new disk, so this step uses NixOS's own installer, in
   two parts: first the system is built onto the new disk with `nom` showing the progress tree
   (the same one `nh` shows), then `nixos-install` installs it and the boot loader. The build
   downloads the system and compiles bootvine and lanzaboote, so it takes a while.

   ```bash
   sudo nix --experimental-features 'nix-command flakes' build .#nixosConfigurations.g15.config.system.build.toplevel --store 'local?root=/mnt&require-sigs=false' --eval-store auto --no-link --log-format internal-json -v |& nom --json
   ```

   ```bash
   system=$(nix --experimental-features 'nix-command flakes' eval --raw .#nixosConfigurations.g15.config.system.build.toplevel.outPath)
   ```

   Put the age key back before installing, so the new system can decrypt its secrets (your SSH
   key, see [Secrets in the repo](#secrets-in-the-repo-sops-nix)). Both commands ask for the age
   key's passphrase (keep it in a password manager). The first only checks it: it must print the
   `age1…` key that is in `.sops.yaml`. The second writes the key to the new disk, readable by root
   only. It runs `age` inside `sudo` on purpose: piping `age` into `sudo` makes both read the
   keyboard at once wherever sudo asks for a password, and the passphrase gets split between them.

   ```bash
   nix --experimental-features 'nix-command flakes' shell nixpkgs#age --command sh -c 'age --decrypt secrets/age-key.txt.age | age-keygen -y'
   ```

   ```bash
   sudo nix --experimental-features 'nix-command flakes' shell nixpkgs#age --command sh -c 'umask 077 && mkdir -p /mnt/var/lib/sops-nix && age --decrypt -o /mnt/var/lib/sops-nix/key.txt secrets/age-key.txt.age'
   ```

   ```bash
   sudo nixos-install --system "$system" --no-root-passwd
   ```

   - `--store 'local?root=/mnt…'` puts the built system on the new disk; the USB stick's own
     store lives in RAM and is too small for it.
   - `require-sigs=false` applies to that new store only, for this one build. Some files the
     build needs are already in the USB stick's store, which comes from the ISO image without
     signatures; copying them to the new disk would otherwise stop with `cannot add path …
     because it lacks a signature by a trusted key`. Downloads still come over HTTPS from
     cache.nixos.org, and the installed system checks signatures as usual.
   - `--eval-store auto` keeps the build recipes (`.drv` files) in the USB stick's store, where
     `nom` can read them. (Piping `nixos-install` itself into `nom` works too, but then the
     recipes are only on `/mnt` and `nom` prints `DerivationReadError … does not exist` all the
     way through.)
   - `--log-format internal-json -v` makes Nix print machine-readable progress, which
     `nom --json` draws as a tree. `|&` sends both output streams to `nom`.
   - The second command looks up the path of what was just built; `nixos-install --system`
     installs exactly that, without building again.
   - `--no-root-passwd`: no root password is needed. Your user is an admin through the `wheel`
     group, and step 8 sets its password.
   - Without `nom`, plain `sudo nixos-install --flake .#g15` does all of this in one step (it
     then asks for a root password at the end).

8. **Set your own password.** The config sets none on purpose, and without one you cannot log in:

   ```bash
   sudo nixos-enter --root /mnt -c 'passwd mateus'
   ```

9. **Take the repository with you**, including the edits from step 5, to the place `nh`
    expects it:

    ```bash
    sudo mkdir -p /mnt/home/mateus/Code
    ```

    ```bash
    sudo cp -r . /mnt/home/mateus/Code/nix-config
    ```

    ```bash
    sudo nixos-enter --root /mnt -c 'chown -R mateus:users /home/mateus'
    ```

10. **Reboot into the new system** and pull the stick out when the screen goes dark:

    ```bash
    reboot
    ```

    bootvine asks for the disk passphrase, then the ctOS lock asks for the password of `mateus` (the one
    from step 8); the desktop loads behind it and is there when it fades out. `SUPER + Return` opens a
    terminal.

11. **Finish.** Connect to Wi-Fi from the bar (click the icons on the right). Then confirm that
    rebuilding works from the installed system (`nh` is installed now, so the aliases work) and
    put your own name on the commit from step 5:

    ```bash
    cd ~/Code/nix-config
    ```

    ```bash
    nrt
    ```

    ```bash
    git commit --amend --reset-author --no-edit
    ```

12. **Secure Boot:** continue with [C. Turn on Secure Boot](#c-turn-on-secure-boot-after-path-a-or-b).

If something goes wrong:

- **disko or `nixos-install` stops with an error:** nothing is bootable yet, but both can simply be
  run again from the same terminal after fixing the cause.
- **The new system does not boot or you cannot log in:** boot the USB stick again, repeat steps 3
  to 5, then mount the installed system without formatting (`--mode mount` instead of
  `--mode destroy,format,mount` in the command of step 6). After that, `nixos-install` and
  `nixos-enter` from steps 7 and 8 work again.

### C. Turn on Secure Boot (after path A or B)

The system already boots through lanzaboote (signed systemd-boot, `modules/nixos/boot.nix`), but the
firmware does not check signatures until you enroll your keys and switch Secure Boot on. Do this
once, after the first switch (path A) or the first boot of the new system (path B). Your keys are
created automatically at that first boot (`/var/lib/sbctl`).

1. **Sign everything with the new keys, then check.** The very first install could not sign yet,
   because the keys did not exist; this `nrs` signs everything:

   ```bash
   nrs
   ```

   ```bash
   sudo sbctl status
   ```

   ```bash
   sudo sbctl verify
   ```

   `status` must show your keys as installed. `verify` lists the boot files: everything must be
   signed except the files under `EFI/nixos/` whose names start with `kernel-`. Those are expected
   to show as not signed: the signed generation file in `EFI/Linux/` holds a hash of its kernel and
   checks it before loading it. If anything else is not signed, run `nrs` again before going on.

2. **Put the firmware in Setup Mode.** Reboot, press `F2` at the Dell logo and open **Boot
   Configuration**. Under **Expert Key Management**, switch **Enable Custom Mode** on, select **PK**
   in "Custom Mode Key Management", press **Delete**, then **APPLY CHANGES** and **EXIT**.
   - Leave "Deployed Mode" selected and Secure Boot itself off for now.
   - Do not press "Reset All Keys": it puts Dell's Platform Key back and you leave Setup Mode.

   Back in NixOS, check that the firmware is now in Setup Mode:

   ```bash
   sudo sbctl status
   ```

   It must say `Setup Mode: ✗ Enabled` (the ✗ only means "not protected yet") and no longer list
   `builtin-PK`.

3. **Enroll your keys, together with Microsoft's and Dell's:**

   ```bash
   sudo sbctl enroll-keys --microsoft --firmware-builtin
   ```

   Your key becomes the Platform Key, so only you decide which keys are trusted. Keep
   `--microsoft`: the NVIDIA card's own firmware is signed by Microsoft, and without that key the
   firmware can refuse it and the laptop may not show a picture at all. `--firmware-builtin` also
   keeps the keys the firmware shipped with (Dell's), so what Dell signed for this laptop keeps
   working. Afterwards `sudo sbctl status` shows `Setup Mode: ✓ Disabled` and lists `microsoft`
   and `builtin-db`/`builtin-KEK`.

   If it stops with `File is immutable: /sys/firmware/efi/efivars/…`, the kernel is protecting
   those variables from accidental changes. Remove that protection for the files it names (the
   command fetches `chattr`, which is not installed), then run `enroll-keys` again:

   ```bash
   sudo "$(nix build --no-link --print-out-paths nixpkgs#e2fsprogs.bin)/bin/chattr" -i /sys/firmware/efi/efivars/KEK-8be4df61-93ca-11d2-aa0d-00e098032b8c /sys/firmware/efi/efivars/db-d719b2cb-3d3a-4596-a3bc-dad00e67656f
   ```

4. **Turn Secure Boot on:** reboot, `F2`, Boot Configuration, enable **Secure Boot**, APPLY
   CHANGES, EXIT.

5. **Check** once NixOS is up:

   ```bash
   bootctl status
   ```

   It must say `Secure Boot: enabled (user)`.

If the laptop refuses to boot after step 4, go back into the firmware (`F2`) and turn Secure Boot
off: the system starts exactly as before, with your keys still enrolled. To start over with Dell's
original keys, use "Reset All Keys" in the same menu (with Secure Boot off).

After a reinstall (path B) the old keys were erased with the disk while the firmware still has
them, so repeat this whole section: Setup Mode, enroll the new keys, Secure Boot on.

### D. Test a reinstall in a VM (nothing on the laptop changes)

Before a real reinstall, try it in a virtual machine. disko partitions virtual disks exactly like
the real one (LUKS, btrfs subvolumes, encrypted swap) and boots this system on them, in a window:

```bash
nix run .#nixosConfigurations.g15.config.system.build.vmWithDisko
```

- **It is throwaway.** The VM's disks live in a temporary folder that is deleted when the VM
  closes, so every run starts from a fresh install and nothing is kept. The first run builds a
  base disk image in the Nix store; it is unreferenced, so the next clean-up (`nh clean all`, or
  the automatic weekly one) deletes it.
- **Passwords inside the VM:** the disk passphrase is `disko` (disko's test passphrase) and the
  login password for `mateus` is `test`. Both are set only for the VM in `modules/nixos/vm-test.nix`;
  the real laptop keeps its own.
- **What it checks:** that the disk layout, encryption, boot and services come up on a fresh disk.
  `systemctl --failed` inside it shows whether anything broke.
- **What it does not check:** NVIDIA (there is none in the VM), Secure Boot (the VM boots the kernel
  directly) and your secrets (the VM has no age key, so the SSH key is not set up; test that by hand
  as below). The desktop may not start in the VM's basic graphics; if the login screen does not
  appear, `Ctrl+Alt+F2` in the VM window (or QEMU's View menu) gives a text login.
- Close the window (or run `poweroff` inside) to end it.

**Test the SSH key restore in the VM too.** It is the step a reinstall depends on most: if it
works on this fresh machine, a real reinstall gets your key back. Start the VM with the repo shared
into it (NixOS VMs mount the folder in `SHARED_DIR` at `/tmp/shared`; the repo holds only encrypted
secrets):

```bash
SHARED_DIR=$PWD nix run .#nixosConfigurations.g15.config.system.build.vmWithDisko
```

Inside the VM, log in and run the test script (the VM window has no shared clipboard, so a script
saves typing):

```bash
bash /tmp/shared/scripts/vm-restore-test.sh
```

It asks for the age passphrase, then for the SSH key's passphrase, and shows each result: the
`age1…` key from `.sops.yaml`, the SSH key's fingerprint (the same as `ssh-keygen -lf
~/.ssh/id_ed25519` on the laptop) and GitHub's `Hi Mateusbl!`. The decrypted keys exist only in the
VM's home folder and are deleted with it.

### After either install

- **SSH key:** comes from sops-nix, so it is the same key as before the reinstall. Check with
  `ls -l ~/.ssh/id_ed25519` (a link to `/run/secrets/ssh/id_ed25519`). After path A, or if path B's
  key step was skipped, `/var/lib/sops-nix/key.txt` is missing. Put it back from the repo (sudo
  asks for your password first, then age for the age passphrase), then `nrs`:

  ```bash
  sudo nix shell nixpkgs#age --command sh -c 'umask 077 && mkdir -p /var/lib/sops-nix && age --decrypt -o /var/lib/sops-nix/key.txt secrets/age-key.txt.age'
  ```

  The first use of the key in a session asks for its passphrase once.
- **Projects:** run `direnv allow` once in each project that has an `.envrc`. `docs/devshell-contract.md`
  lists what a project's devenv must provide for Neovim.
- **Secrets:** oo7 creates its keyring at the first login. Verification steps are in `docs/oo7-notes.md`.
- **Secure Boot:** off until you do [C. Turn on Secure Boot](#c-turn-on-secure-boot-after-path-a-or-b).

## Daily use

Work in `~/Code/nix-config`. Nix only sees files that git tracks, so `git add` new files before you
build.

| Alias | Command | What it does |
| --- | --- | --- |
| `nrt` | `nh os test -H g15` | build and activate until the next reboot; no boot entry |
| `nrs` | `nh os switch -H g15` | build, activate and make it the default boot entry |
| `clean` | `nh clean all --keep-since 4d --keep 3` | delete old generations |
| | `nix fmt` | format every `.nix` file with nixfmt |
| | `nix flake update` | update all inputs (`flake.lock`) |
| | `nix flake check` | evaluate the whole system without building it |

`-H g15` is needed because `nh` otherwise looks for a flake output named after the machine's hostname,
which is still `nixos` (set in `flake.nix`). If you change `hostname` there to `g15`, plain
`nh os switch` works too.

## Power

Settings live in `modules/nixos/power-sleep.nix` (the NVIDIA card sleeps by itself, see `nvidia.nix`).
Nothing is throttled to save battery: the panel stays at 120 Hz and Wi-Fi power saving is off (set explicitly; the kernel default has it on).

- **Power profile:** every boot starts in `balanced`, on the charger and on battery. The bar's settings panel has a button to change it by hand (`performance` for games or builds); that lasts until the next reboot.
- **Low-battery safety net (UPower):** low at 20%, critical at 10%, hibernate at 5%. A notification
  warns at 20% and again (critical) at 10% (`home/battery-warning.nix`).
- **Failed services:** 30 s after the desktop starts, a critical notification appears if any system
  or user service failed (`home/failed-units.nix`); `systemctl --failed` and
  `systemctl --user --failed` list them.
- Idle behaviour: dim after 5 min, lock after 10, screen off after 11, suspend-then-hibernate after 30 (and on lid close after 2 h of sleep).

## Out of memory

`modules/nixos/oom.nix` runs earlyoom. When less than 10% of RAM is available and less than 20% of swap
is free, it ends the biggest process (SIGTERM, then SIGKILL at half those values) instead of letting the
desktop freeze. It avoids the session (Hyprland, Waybar, mako, PipeWire, oo7, ...), prefers browser tab
processes, and sends a desktop notification naming what it killed.

## Disks (disko)

`hosts/g15/disko.nix` declares the whole disk:

| Partition | Size        | Contents                                                                                 |
| --------- | ----------- | ---------------------------------------------------------------------------------------- |
| ESP       | 1 GiB       | vfat → `/boot` (`fmask=0077,dmask=0077`)                                                 |
| swap      | RAM + 2 GiB | LUKS (`cryptswap`) → swap, also `boot.resumeDevice` for hibernation                      |
| root      | rest        | LUKS (`cryptroot`) → btrfs: top level `/`, subvolumes `home` → `/home`, `nix` → `/nix`  |

Every btrfs mount uses `compress=zstd,noatime`. These options used to be in `storage.nix`.

The swap size follows the RAM: `my.disk.ramGiB` (in `hosts/g15/default.nix`) plus
`my.disk.swapOffsetGiB` (2 GiB by default). Nix cannot read the RAM itself, so path B of the
install guide writes the real value just before partitioning. The sizes are only used when disko
partitions a disk; changing them on an installed machine changes nothing.

The laptop is installed with this layout: the config finds the partitions by the GPT labels disko
gives them (`disk-main-ESP`, `disk-main-swap`, `disk-main-root`), not by UUID.

A fresh install with disko is described step by step under [Installation](#installation), path B.

## NVIDIA

PRIME offload: the Intel iGPU drives the desktop and the RTX 3050 sleeps until you need it.
The basics come from nixos-hardware profiles in `flake.nix`: the TigerLake profile (Intel video drivers,
microcode, GuC/HuC firmware for the iGPU with `i915.enable_guc=3`) and `common-gpu-nvidia` (driver,
PRIME offload, `nvidia-offload`, nouveau blacklisted). `modules/nixos/nvidia.nix` adds the bus IDs,
power management, 32-bit graphics and the open kernel modules.
Run a program on the dGPU with:

```bash
nvidia-offload <program>
```

The bus IDs (`PCI:0:2:0` and `PCI:1:0:0`) come from `lspci | grep -E "VGA|3D"`.

The kernel modules are NVIDIA's open-source ones (`hardware.nvidia.open = true`), which NVIDIA
recommends for this card. If the card misbehaves after a driver update, set it back to `false` in
`modules/nixos/nvidia.nix` to try the closed modules. Check which one is loaded with:

```bash
modinfo -F license nvidia
```

`Dual MIT/GPL` means open, `NVIDIA` means closed.

## Boot screen (bootvine)

`modules/nixos/bootvine.nix` turns on `services.bootvine`: a live tree of systemd jobs on the boot
console (initrd, stage 2 and shutdown). It relies on the systemd-based initrd, which is the only one
this nixpkgs still has.

- **Source:** bootvine's own flake, the `bootvine` input in `flake.nix` (codeberg.org/wvhulle/bootvine,
  pinned in `flake.lock`). Its NixOS module and its package come from there. nixos-unstable has the
  package but not yet a module, which is why the flake is used.
- **Compiled here:** the package is built from source on this machine (crane, with the Rust toolchain the
  project pins), so the first rebuild takes a while. Its Cachix cache is not used: Nix only honours
  `nixConfig` from the top-level flake, and `accept-flake-config = false` blocks it anyway. The only
  binary cache in use is cache.nixos.org.
- **Later:** once nixpkgs ships its own `services.bootvine`, delete the input and the import in
  `bootvine.nix`; declaring the options twice would be an error.
- **Update it** with `nix flake update bootvine`.
- It sits in the boot path (it shows the LUKS passphrase prompt). Try it with `nrt` first, which
  does not change the boot menu, and keep the previous generation selectable.
- Tuning goes in `services.bootvine.settings` (see the comment in the file).

## Secure Boot (lanzaboote)

The boot loader is systemd-boot, installed and signed by
[lanzaboote](https://github.com/nix-community/lanzaboote) (`modules/nixos/boot.nix`). Each
generation becomes one signed file (kernel, initrd and command line together), so with Secure Boot
on, the firmware only starts what your keys signed. The boot menu, the 10-generation limit and
rollbacks work as before, and editing the kernel command line from the menu is off.

- **Source:** the `lanzaboote` input in `flake.nix`, pinned to release v1.2.0 and compiled on this
  machine (it is not in nixpkgs). Its Cachix is not used, like bootvine's.
- **Keys:** your own, in `/var/lib/sbctl`, created automatically at the first boot after switching
  (`generate-sb-keys.service`). Until they exist, lanzaboote installs unsigned files, which still
  boot while Secure Boot is off. Never put these keys in git.
- **NVIDIA and hibernation keep working:** nothing in this config turns on kernel lockdown or forced
  module signatures, which are what would block them.

### Turning it on

The steps are part of the install guide: [C. Turn on Secure Boot](#c-turn-on-secure-boot-after-path-a-or-b).
Updates need nothing extra afterwards: every `nrs` signs the new generation.

## Editor

### Neovim

`home/editor/neovim/` is a nixvim configuration, one file per topic:

| File | What it does |
| --- | --- |
| `default.nix` | entry point, `my.neovim.*` switches, editor-wide tools (ripgrep, fd, fzf, lazygit) |
| `options.nix`, `keymaps.nix` | editor options and core keymaps (leader = Space), plus VS Code aliases (`<C-p>`, `<C-S-p>`, `<C-S-f>`, F2, F12, `<C-.>`, …) |
| `ui.nix` | Stylix colours (transparent inside Ghostty), lualine, bufferline, which-key, noice, dropbar breadcrumbs |
| `navigation.nix` | neo-tree, oil, fzf-lua, flash, grug-far, trouble, todo-comments, persistence, toggleterm, undotree |
| `completion.nix`, `treesitter.nix` | blink.cmp + snippets; treesitter, text objects, sticky scroll |
| `lsp.nix`, `format.nix` | LSP keymaps and inlay hints; conform.nvim (format on save, `<leader>uf` toggles) |
| `git.nix` | gitsigns, lazygit, diffview |
| `debug.nix`, `test.nix`, `tasks.nix` | nvim-dap + UI (reads `.vscode/launch.json`), neotest, overseer (reads `.vscode/tasks.json`) |
| `devshell.nix` + `lua/devshell.nix` | starts every project tool inside that project's direnv environment |
| `languages/java.nix` | jdtls (workspace per project), Java debugging/tests, Spring Boot run task |
| `languages/python.nix` | pyright, ruff, debugpy, pytest or Django runner, Django templates |
| `languages/web.nix` | vtsls, ESLint, Tailwind, biome/prettier, js-debug, jest/vitest |
| `languages/nix.nix`, `languages/config-files.nix` | nil, nixfmt; JSON/YAML (SchemaStore), TOML, Markdown, shell, Docker, HTML/CSS |
| `optional.nix` | off by default: kulala (HTTP), vim-dadbod-ui (databases) |
| `performance.nix` | Lua loader, byte-compiled config, merged plugin directory |

**Who provides what.** The editor installs only language-agnostic tools: nil, nixfmt,
lua-language-server, stylua, bash-language-server, shellcheck, shfmt, taplo, marksman,
mdformat, and the JSON/YAML/HTML/CSS/Docker servers. Each project's devenv provides its own
JDK, jdtls, Python, pyright, ruff, Node, vtsls, eslint, prettier, debug adapters and test
runners. `docs/devshell-contract.md` lists what each stack needs, with a `devenv.nix` example.

**How project tools are found.** For each file, Neovim looks for the nearest `.envrc`, loads
that environment once (if `direnv allow` was run) and starts the project's tools with it.
Two projects open at the same time each use their own toolchain. Without a devshell the editor
still works: config files get full LSP and formatting, and project languages show one clear
message such as `jdtls not found: no devshell here`.
- `:DevshellStatus` (`<leader>cD`) shows the `.envrc` state and every expected tool with its path and version.
- `:DevshellReload` reloads the environments after you change a devshell.

**Cheat sheet.** Leader is **Space**: press it and wait, and which-key shows what comes next.
The most used keys (the full list, with the VS Code equivalents, is in `docs/neovim-cheatsheet.md`):

| What | Keys |
| --- | --- |
| Find file | `<C-p>`, `<leader><space>`, `<leader>ff` |
| Recent files | `<leader>fr` |
| Search text in the project | `<leader>/`, `<leader>sg` |
| Search and replace in the project | `<leader>sr` |
| Open buffers / previous / next | `<leader>,` / `<S-h>` / `<S-l>` |
| File tree / edit folder as text | `<leader>e` / `-` |
| Go to definition / references | `gd` / `gr` |
| Hover docs | `K` |
| Rename symbol | `<F2>`, `<leader>cR` |
| Code action (quick fix) | `<C-.>`, `<leader>ca` |
| Format file (also on save) | `<leader>cf` |
| Problems list / next problem | `<leader>xx` / `]d` |
| Comment line | `gcc` |
| Move line down / up | `<A-j>` / `<A-k>` |
| Save | `<C-s>` |
| Debug: start / breakpoint / step over / into | `<F5>` / `<F9>` / `<F10>` / `<F11>` |
| Test at cursor / tests in file | `<leader>tr` / `<leader>tt` |
| Run a task (tasks.json, npm, ...) | `<leader>or` |
| Git (lazygit) / blame line | `<leader>gg` / `<leader>gb` |
| Terminal | `<C-/>`, `<leader>ft` |
| Project tools found (devshell status) | `<leader>cD` |
| Restore last session for this folder | `<leader>qs` |
| Undo history | `<leader>uu` |

**Docs:**
- `docs/neovim-cheatsheet.md`: VS Code action → key
- `docs/neovim-decisions.md`: why things are the way they are, and open questions

Switches (set in `home/default.nix`):

```nix
my.neovim.languages.java.enable = false;          # also: python, web
my.neovim.debug.enable = false;                   # also: test, tasks
my.neovim.languages.python.testRunner = "django"; # default "pytest"
my.neovim.optional.http.enable = true;            # also: database
```

## Files: Yazi

`home/yazi.nix` sets up [Yazi](https://yazi-rs.github.io) with its **default keymap**, so
tutorials match.
- **Start it:** `y` in zsh (cds to Yazi's last folder when you quit with `q`), or
  `SUPER+E` (opens it in Ghostty). It is the only file manager.
- **Openers:** text and code → `$EDITOR` (Neovim), images → imv, audio/video → mpv, PDF →
  tdf (in the terminal), archives → Yazi's extract (7zip), anything else → `xdg-open`. These are
  also the desktop defaults. Directories open in Yazi, `text/plain` in Neovim and PDFs in tdf,
  each in a Ghostty window.
- **File dialogs:** when an app asks to open or save a file (LibreWolf's upload or download
  dialog), Yazi opens in a floating window instead of a GTK dialog
  (xdg-desktop-portal-termfilechooser). Pick a file with `Enter` (several: `Space` first, then
  `Enter`); to save, go to the folder, edit the name in the file it shows, and quit. `q` without
  choosing cancels.
- **Previews:** images (kitty graphics protocol, native in Ghostty), video, PDF, archives,
  SVG, JSON, Markdown and code. The tools come with nixpkgs' Yazi wrapper.
- **Plugins** (from nixpkgs `yaziPlugins`): git status signs, mount (`M`, also for USB
  drives), chmod (`c m`). These keys are unused in Yazi's defaults.
- **Help:** Yazi's live help is `~` or `<F1>`. To debug the setup, run `ya env`.

Optional: `my.neovim.optional.yazi.enable = true;` adds yazi.nvim on `<leader>y` in Neovim.

## Desktop keys and helpers

| Key | Does |
| --- | --- |
| `ALT+Tab` | window picker (hyprlauncher), most recently used first: `ALT+Tab` then `Enter` jumps back to the previous window; type to filter, arrows to move |
| `SUPER+1`…`SUPER+0` | workspaces 1–10; with `SHIFT`, move the window there |
| three-finger swipe left/right | previous / next workspace |
| `SUPER+L` / `SUPER+Escape` | lock (the ctOS lock screen) |
| `SUPER` + arrows, or `SUPER+H/J/K` | focus the window left / down / up / right; with `SHIFT` (and `H/J/K/L`), move it |
| `SUPER+SHIFT+Escape` | power menu (hyprlauncher): lock, suspend, hibernate, reboot, poweroff, logout. Nothing happens unless you pick one; reboot, poweroff and logout close every app first (hyprshutdown) |
| `Print` | region screenshot to the clipboard |
| `Shift+Print` / `Ctrl+Print` | region / full screen to `~/Pictures/Screenshots`, with a notification |
| `SUPER+Print` | region opened in satty to draw arrows, text or blur; `Ctrl+S` saves, `Ctrl+C` copies |
| `SUPER+SHIFT+V` | clipboard history (cliphist, started with the session) |
| `SUPER+.` | emoji picker (hyprlauncher): copies the emoji; paste it with `Ctrl+V` |
| `XF86AudioPlay/Next/Prev` | media control via playerctl, sent to the last used player (playerctld) |
| Volume / brightness / mute keys | change the value and show it in a small notification with a bar, bottom centre (5% steps, volume up to 150%) |
| `SUPER+M` | log out (apps are closed first, so they can save) |

- The bar is Waybar (`home/bar.nix`): workspaces and window title on the left, the clock in the middle (hover for a calendar), and on the right CPU, memory, temperature, volume, brightness, Wi-Fi, Bluetooth, power profile, battery, tray, the bell and POWER. Clicks:
  - `VOL`: hyprpwcenter, the mixer (outputs, inputs, per-app volume); right-click mutes, scroll changes the volume
  - `BRI`: scroll changes the brightness
  - `NET`: nmtui (Wi-Fi networks, VPNs, editing connections); `BT`: bluetui (scan, pair, connect). Both open in a floating terminal window
  - `PWR`: cycles power-saver / balanced / performance
  - `BELL`/`DND`: do not disturb on/off (low-battery warnings still show); right-click brings back the last dismissed notification
  - `POWER`: the power menu
- Notifications are mako's: popups in the top-right corner, gone after 5 seconds (click one to dismiss it).
- Bluetooth is on from boot; turn it off in bluetui when you don't need it.
- Login: the ctOS greeter (`modules/nixos/ctos-greeter.nix`), an animated "terminal" login inspired by Watch Dogs' ctOS, in the palette colours, with real information instead of upstream's made-up texts (your name, the machine, NixOS and kernel versions, timezone); its logos are upstream's. It types out a boot sequence, then asks for your password.
  - **At boot** (`my.ctosGreeter.autologin`, on by default) you log in through the ctOS *lock*: greetd starts Hyprland straight away, and the session's first step puts up the lock and waits until it covers every screen; only then do the bar, wallpaper and other session services start, behind it. After the password the lock fades out and the desktop is simply there: one program owns the screen from the login animation to the desktop, so there is no gap, black screen or console in between. The disk passphrase you type at boot, and then the lock's password, still protect the machine. The keyring (oo7) should unlock with the lock's password (the lock uses the same `login` PAM service as before); if it ever asks for its password separately, set `my.ctosGreeter.autologin = false;` and say so in `docs/questions.md`.
  - **After logging out**, and with `my.ctosGreeter.autologin = false;`, greetd runs the ctOS login screen itself (in cage). After the password it fades to black until Hyprland's first frame: the text console underneath is cleared and its cursor hidden when the login screen starts, and Hyprland's first frames are black too (no logo, no splash text). Instead of a password you can type commands: `help`, `users`, `desktops`, `chusr <name>`, `chdesk <name>`. It runs in cage, a small kiosk compositor, with Quickshell from nixpkgs; the source is pinned to one commit (`modules/nixos/lib/ctos-src.nix`, shared with the wallpaper), so updating it means changing `rev` and `hash` there. If it ever fails to start, `Ctrl+Alt+F2` gives a text login, and `my.ctosGreeter.enable = false;` brings back tuigreet, a text login prompt. After login, home-manager starts the session services (bar, idle, wallpaper, clipboard, ...) with Hyprland and stops them when you log out; there is no UWSM.
- Browser: LibreWolf (Firefox with privacy and security settings on by default, uBlock Origin included). It deletes cookies and history when it closes; change that in its Settings → Privacy & Security if you want to stay logged in.
- The lock screen is ctOS too (`SUPER+L`, `SUPER+Escape`, after 10 idle minutes and before suspend): `ctos-lock`, run by hypridle (`home/lock-idle.nix`), with the full animation, since it is also the login at boot. It fades out when it unlocks. The after-password animation is upstream's current one (a progress bar); the README video in the ctOS repository shows its older ID-card version, which upstream replaced. If it ever froze: `Ctrl+Alt+F2`, log in, run `hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("ctos-lock")'` (Hyprland lets a new lock screen replace a crashed one), then `Ctrl+Alt+F1`. With `my.ctosGreeter.enable = false;` hyprlock is the lock screen again.
- Hyprland's own animations match it (`home/hyprland.nix`): short and mechanical, no bounce. Windows grow in from 90% and shrink away, the bar, launcher and notifications slide in from their edge, workspaces slide sideways.
- The launcher is hyprlauncher (`SUPER+D`, `home/launcher.nix`): apps, plus emoji after `.`, maths after `=` and fonts after `'`. The power menu, the clipboard picker and the window picker use it too. The Hypr tools (launcher, mixer, password prompts, shutdown screen, `hyprsysteminfo`) share one look set from the Stylix palette.
- Keyboard: US with accents on `AltGr` (right Alt): `AltGr+,` = ç, `AltGr+'` then a vowel = á, `AltGr+~` then a = ã. Plain `'` and `"` still type at once.
- Monitors: two modes, switched by Hyprland by itself when you plug or unplug a screen (`monitor` in `home/hyprland.nix`). Laptop only: the panel at 1920x1080 and 120 Hz. HDMI plugged in: the panel stays on, the external screen goes to its left at its highest refresh rate. The panel is never switched off, so the laptop is always usable. With a screen plugged in, closing the lid does not suspend (systemd treats that as docked); unplug first, or use the power menu.
- Small utility windows float centred instead of tiling: the mixer and system info, Wi-Fi, Bluetooth and file dialogs (started as `ghostty --class=tui.<name>`) and the screenshot editor (`window_rule` in `home/hyprland.nix`).
- Password prompts for apps that need administrator rights come from hyprpolkitagent (hyprtoolkit, no GTK/Qt).
- Portals: Hyprland's own portal handles screenshots, screen sharing and global shortcuts (assigned by name in `modules/nixos/desktop.nix`); open/save dialogs are Yazi.
- No Qt theme and no `nvidia-settings`: nothing installed uses Qt, and `nvidia-smi` shows the GPU's state in a terminal.
- Optional, off by default, in `home/desktop-extras.nix`:
  - `my.desktop.nightLight.enable`: hyprsunset, warmer colours from 20:00.
  - `my.desktop.colorPicker.enable`: hyprpicker on `SUPER+SHIFT+C`.
  - `my.desktop.screenRecorder.enable`: wf-recorder on `SUPER+SHIFT+R`. It records a region and encodes on the CPU, so it works with the NVIDIA hybrid setup.

## Secrets: oo7

`modules/nixos/secrets.nix` makes [oo7](https://github.com/linux-credentials/oo7) the only Secret
Service. The keyring unlocks with your login password: greetd's PAM service and the ctOS lock (which is the login at boot) both use `login`, which has pam_oo7. The CLI is `oo7-cli` (store / lookup /
search / delete). gnome-keyring is forced off. Verification steps, gaps and the fallback are in
`docs/oo7-notes.md`.

## Secrets in the repo: sops-nix

`modules/nixos/sops.nix` decrypts `secrets/secrets.yaml` at boot into `/run/secrets` (in memory,
gone at shutdown) and links each secret where it belongs. Today that is the SSH key:
`~/.ssh/id_ed25519` is a link to `/run/secrets/ssh/id_ed25519`, readable only by you. Its public
half is plain text in `home/git.nix`.

- The one key that unlocks everything is the age key in `/var/lib/sops-nix/key.txt` (root only,
  never in git). `secrets/age-key.txt.age` is a copy locked with a passphrase, which the install
  guide restores (path B, step 7). Keep the passphrase in a password manager: without it and
  without the laptop, the secrets are lost.
- Edit the secrets (sops opens them decrypted in `$EDITOR` and encrypts again on save):

  ```bash
  sudo SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt nix shell nixpkgs#sops --command sops secrets/secrets.yaml
  ```

- Add a secret: add it in that editor, declare it under `sops.secrets` in `modules/nixos/sops.nix`,
  then `nrs`.
- Never paste the output of a command that prints `key.txt` or a decrypted secret anywhere. To check
  that a decrypted copy matches, compare with `cmp -s` (prints nothing) instead of `diff`.

## Version control: jj + git

Git and [Jujutsu](https://jj-vcs.github.io) share one identity (`home/identity.nix`).
- jj repos are colocated, so git, lazygit and gitsigns keep working.
- Diffs go through delta. The TUI is `jjui`.
- Remotes are reached over SSH through `services.ssh-agent`. The key comes from sops-nix (see [Secrets in the repo](#secrets-in-the-repo-sops-nix)). The first use of a key in a session asks for its passphrase and adds it to the agent (`AddKeysToAgent yes`), so later pushes don't ask again.
- There is no `gh`; pull requests are made in the browser.

git → jj translations are in `docs/jj-cheatsheet.md`.

## Snapshots of /home

`modules/nixos/snapshots.nix` runs btrbk once a day and keeps 14 daily read-only
snapshots of the `home` subvolume in `/.snapshots` (root only). To get a file back:

```bash
sudo ls /.snapshots
```

```bash
sudo cp /.snapshots/home.<date>/<user>/path/to/file ~/path/to/file
```

These snapshots are on the same disk, so they are **not** a backup. Off-disk backups are
made by hand, outside this config.

## Speed

The base is current: `nixos-unstable`, the newest kernel (`linuxPackages_latest`), dbus-broker, a
systemd initrd and zstd-compressed zram. Update everything to the newest revisions with
`nix flake update`. `modules/nixos/performance.nix` adds:

- **sched_ext scheduler:** `scx_lavd` through `services.scx-loader`. Made for laptops and handhelds
  (the Steam Deck): it keeps the desktop, audio and games responsive while a build uses every core,
  and it is power-aware. The kernel falls back to its built-in scheduler by itself if a sched_ext
  scheduler misbehaves. `scxctl get` shows what is running; `scxctl switch --sched bpfland` tries
  another one until the next boot.
- **Memory:** the sysctl values recommended for zram (swap idle pages to compressed RAM early).
- **Network:** BBR congestion control with the `fq` queueing discipline.

Deliberately not done: disabling CPU security mitigations, and putting `/tmp` in RAM (large local
builds would run out of memory).

## Security settings

- **sudo-rs** instead of sudo, usable only by the `wheel` group (`modules/nixos/users.nix`).
- **Nix daemon:** only `wheel` members may build or add to the store (`allowed-users` in
  `modules/nixos/nix.nix`).
- **`/tmp` is emptied at every boot** (`boot.tmp.cleanOnBoot` in `modules/nixos/boot.nix`).
- **Kernel and network** (`modules/nixos/hardening.nix`): kernel addresses hidden, `dmesg` only
  with `sudo`, ICMP redirects and source-routed packets ignored.
- **Locking before sleep:** suspend waits until the lock screen is really up
  (`inhibit_sleep` in `home/lock-idle.nix`), so the desktop never shows on resume.
- **Login screen:** runs as its own `greeter` user, Wayland only (no X server behind it). At boot greetd logs you in automatically behind the ctOS lock (see Login); the encrypted disk's passphrase and the lock's password are what protect the machine, and a crashed lock leaves Hyprland locked, not open.
- **CI:** read-only token, GitHub Actions pinned to commits, no credentials left in the checkout.
- Also: Secure Boot with your own keys (lanzaboote), full-disk encryption (LUKS), nftables
  firewall, rootless Podman, oo7 as the only keyring, and LibreWolf as the browser.

## Nix builds

Builds run at idle CPU and disk priority (`nix.daemonCPUSchedPolicy` / `daemonIOSchedClass` in
`modules/nixos/nix.nix`), so the desktop stays usable while something compiles.

## Binary caches

Only `cache.nixos.org` is used. `accept-flake-config = false` in `modules/nixos/nix.nix`
stops flakes from adding their own substituters, which is what keeps the Cachix caches of the
bootvine and lanzaboote flakes out. To add a cache on purpose, set `extra-substituters` and `extra-trusted-public-keys` there. To
use none at all, set `substituters = [ ]`; everything, including the kernel, is then compiled
locally.

## Testing

Testing happens in **CI** (`.github/workflows/ci.yml`), on every pull request and every push to
`main`. Changes go through a pull request, and it is merged only when CI passes. CI runs:

1. the nixfmt formatting check
2. `nix flake check`: evaluates the whole NixOS and home-manager configuration
3. Hyprland's own config check (`Hyprland --verify-config`) of the generated `hyprland.lua`
4. the login screen: the ctOS greeter is started the way greetd starts it (kiosk mode in cage), on a
   headless screen; it must still be running after a few seconds and must have drawn its screen
5. the lock screen: ctOS in lock mode on a headless sway (which supports Wayland's session lock
   like Hyprland); it must stay up and draw its screen
6. the full system build, the same `nix build` the laptop runs

Updates are tested the same way: every Monday `.github/workflows/update.yml` runs
`nix flake update`, opens (or refreshes) a pull request called "flake.lock: update inputs" and
starts CI on it. Merge it when CI is green, then `jj git fetch`, `jj rebase -d main@origin` and
`nrs` on the laptop. It can also be started by hand from the repository's Actions tab. It needs
one repository setting: Settings → Actions → General → Workflow permissions → "Allow GitHub
Actions to create and approve pull requests".

Results show up on the pull request ("Checks") and under the repository's Actions tab.

There are no automated tests of the running machine. After a switch, `systemctl --failed` and
`systemctl --user --failed` show services that did not start.

## License

GPL-3.0, see [LICENSE](LICENSE).
