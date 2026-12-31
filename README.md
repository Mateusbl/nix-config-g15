# nix-config-g15

My NixOS flake for a **Dell G15 5511** (Intel TigerLake-H + NVIDIA RTX 3050 Mobile).

- **Desktop:** the Noctalia stack, all native programs (no GTK/Qt): the Umbriel compositor (`home/umbriel.nix`), greetd with Noctalia's login screen (noctalia-greeter), the Luciole file manager, which is also every app's open/save dialog (`home/luciole.nix`), and the Noctalia shell (`home/noctalia.nix`): bar, notifications, launcher, control center, lock screen, idle, wallpaper, OSD, clipboard history, screenshots with an annotation editor, session menu and password prompts, in one program. Ghostty and Firefox are the only GTK apps; the PDF viewer and text editing are terminal programs
- **Theme:** colours from the wallpaper everywhere. Noctalia makes a palette from the current wallpaper and applies it live to the desktop, Ghostty, GTK, Neovim, Firefox and the login screen, and writes it into this repo as Stylix's scheme (`modules/nixos/stylix-scheme.json`, read by `modules/nixos/stylix.nix`), so the next `nrs` rebuilds everything else (bootvine, the text console) with it too (see [Wallpapers and colours](#wallpapers-and-colours-wallhaven)). Plain shapes: JetBrains Mono everywhere, square corners and thin 1px frames, Papirus icons with cyan folders, the Bibata cursor, Terminus on the text console. The first wallpaper is Hokusai's *Great Wave off Kanagawa* turned into a night scene (a moonlit cloud bank, the moon in the opening of the clouds, the spray as stars), stored finished in `assets/wallpapers/` at 1920×1080 (the size of both screens). New wallpapers come from Noctalia's picker or Wallhaven (`SUPER+W`)
- **Disks:** declared with [disko](https://github.com/nix-community/disko): LUKS + btrfs, plus encrypted swap used for hibernation
- **User environment:** home-manager as a NixOS module
- **Gaming:** Steam with Proton-GE (`modules/nixos/gaming.nix`), games on the NVIDIA card through `nvidia-offload`
- **Editor:** Neovim (nixvim), set up for Java/Spring, Python (Django, FastAPI) and TypeScript/React/Angular. Project toolchains come from each project's devenv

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
  sops.nix                     sops-nix: decrypts secrets/secrets.yaml at boot (SSH key, GitHub token)
  vm-test.nix                  VM-only settings for the throwaway reinstall test (test password, RAM)
  hardening.nix                kernel and network settings that close small leaks
  nix.nix                      nix settings, flake registry, GC, nh
  nvidia.nix                   PRIME offload (Intel iGPU + NVIDIA dGPU), open kernel modules
  power-sleep.nix              lid/power key (suspend), hibernate at 5% battery, power profile
  oom.nix                      earlyoom: kills a runaway process before the machine freezes
  performance.nix              sched_ext scheduler, zram memory tuning, BBR networking
  audio-bluetooth.nix          PipeWire, Bluetooth
  desktop.nix                  Umbriel (compositor + login session), portals, udisks
  greeter.nix                  login screen: noctalia-greeter (greetd), coloured from Stylix
  podman.nix                   rootless Podman with docker compat
  gaming.nix                   Steam with Proton-GE
  stylix.nix                   theme, fonts, opacity
  stylix-scheme.json           Stylix's colours, written by Noctalia at every wallpaper change (do not edit)
  users.nix                    user account, zsh, sudo-rs
home/                          home-manager modules, one topic per file
  shell.nix  git.nix  cli.nix  session.nix
  umbriel.nix                  Umbriel compositor: keys, keyboard/touchpad, laptop screen, window rules
  noctalia.nix                 Noctalia shell: bar, notifications, launcher, lock, idle, wallpaper, OSD, weather
  noctalia-templates/          colour templates Noctalia fills from the wallpaper (Neovim, Firefox, Stylix)
  editor/neovim/               nixvim, one file per topic (see the Editor section)
  luciole.nix                  Luciole file manager (also the open/save dialog), file viewers
  identity.nix                 name + email, shared by git.nix and jujutsu.nix
  jujutsu.nix                  jj (colocated with git), jjui, SSH agent
  desktop-extras.nix           optional: screen recorder
  failed-units.nix             notification when system or user services failed to start
secrets/
  secrets.yaml                 encrypted secrets (sops + age), readable only with the age key
  age-key.txt.age              the age key itself, locked with a passphrase, for reinstalls
.sops.yaml                     which age key sops encrypts to
scripts/
  vm-restore-test.sh           run inside the VM test: restores the SSH key and checks it on GitHub
  stylix-scheme.sh             makes stylix-scheme.json from the first wallpaper again (devenv: `stylix-scheme`)
assets/wallpapers/             the wallpaper (the night Great Wave), stored finished
docs/                          Neovim docs, devshell contract, jj and oo7 notes, open questions
devenv.nix, devenv.yaml        tools for working on this repo (nil, nixfmt, sops, ...), see below
.envrc                         loads that devenv through direnv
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

4. **Get the repository.** The first command opens a shell that has `git`; stay in it until the
   end.

   ```bash
   nix-shell -p git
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

7. **Install.** `nh` cannot install onto a new disk, so this step uses NixOS's own installer,
   `nixos-install`, with Nix's plain output. It downloads the system (the Noctalia stack
   included, see [The Noctalia stack: where it comes from](#the-noctalia-stack-where-it-comes-from))
   and compiles bootvine and lanzaboote, so allow some time.

   First put the age key back, so the new system can decrypt its secrets (your SSH key, see
   [Secrets in the repo](#secrets-in-the-repo-sops-nix)). Both commands ask for the age key's
   passphrase (keep it in a password manager). The first only checks it: it must print the
   `age1…` key that is in `.sops.yaml`. The second writes the key to the new disk, readable by
   root only. It runs `age` inside `sudo` on purpose: piping `age` into `sudo` makes both read
   the keyboard at once wherever sudo asks for a password, and the passphrase gets split between
   them.

   ```bash
   nix --experimental-features 'nix-command flakes' shell nixpkgs#age --command sh -c 'age --decrypt secrets/age-key.txt.age | age-keygen -y'
   ```

   ```bash
   sudo nix --experimental-features 'nix-command flakes' shell nixpkgs#age --command sh -c 'umask 077 && mkdir -p /mnt/var/lib/sops-nix && age --decrypt -o /mnt/var/lib/sops-nix/key.txt secrets/age-key.txt.age'
   ```

   Then install:

   ```bash
   sudo nixos-install --flake .#g15 --no-root-passwd --max-jobs 2 --cores 6
   ```

   - `--max-jobs 2 --cores 6`: at most 2 packages built at once, 6 compiler threads each (12, the
     G15's thread count). Without it Nix runs one build per thread, each using every thread,
     and the compiles can run out of RAM (the USB stick has no swap). Only the install is limited: later builds with `nh` (`nrt`,
     `nrs`) run at full width.
   - `--no-root-passwd`: no root password is needed. Your user is an admin through the `wheel`
     group, and step 8 sets its password.
   - If it stops (network, a failed build), run it again: it continues where it stopped.
   - If it stops with `cannot add path '/nix/store/…' because it lacks a signature by a trusted
     key`: that file is already in the USB stick's own store, unsigned (the ISO ships it), and
     Nix won't copy it to the new disk unchecked. Copy it yourself with the path from the error,
     then run `nixos-install` again:

     ```bash
     sudo nix --experimental-features 'nix-command flakes' copy --no-check-sigs --to /mnt /nix/store/…
     ```

     The check is skipped only for that file, which comes from the USB stick you booted;
     downloads from cache.nixos.org are still checked.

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

    The USB stick cloned the repository over HTTPS, which GitHub doesn't accept for pushing; point
    it at SSH (your key comes back with sops-nix), so `git push` / `jj git push` work after the
    reboot:

    ```bash
    git -C /mnt/home/mateus/Code/nix-config remote set-url origin git@github.com:Mateusbl/nix-config-g15.git
    ```

10. **Reboot into the new system** and pull the stick out when the screen goes dark:

    ```bash
    reboot
    ```

    bootvine asks for the disk passphrase, then the login screen asks for the password of `mateus` and the password from
    step 8. Umbriel starts after login. `SUPER + Return` opens a terminal.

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

- **disko, the build or `nixos-install` stops with an error:** nothing is bootable yet, but each can simply be
  run again from the same terminal after fixing the cause.
- **The new system does not boot or you cannot log in:** boot the USB stick again, repeat steps 3
  to 5, then mount the installed system without formatting (`--mode mount` instead of
  `--mode destroy,format,mount` in the command of step 6). After that, the build, `nixos-install` and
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
| `clean` | `nh clean all --keep-since 1d --keep 2` | delete old generations now (it also runs by itself every day) |
| `forecast` | `nix-forecast -c ~/Code/nix-config#nixosConfigurations.g15` | how much of the system in the repo is already built on cache.nixos.org; `forecast -s` lists what isn't |
| | `nix fmt` | format every `.nix` file with nixfmt |
| | `nix flake update` | update all inputs (`flake.lock`) |
| | `nix flake check` | evaluate the whole system without building it |

`-H g15` is needed because `nh` otherwise looks for a flake output named after the machine's hostname,
which is still `nixos` (set in `flake.nix`). If you change `hostname` there to `g15`, plain
`nh os switch` works too.

## Power

Settings live in `modules/nixos/power-sleep.nix` (the NVIDIA card sleeps by itself, see `nvidia.nix`).
Nothing is throttled to save battery: the panel stays at 120 Hz and Wi-Fi power saving is off (set explicitly; the kernel default has it on).

- **Power profile:** every boot starts in `balanced`, on the charger and on battery. Noctalia's control center (`SUPER+A`) changes it by hand (`performance` for games or builds); that lasts until the next reboot.
- **Low-battery safety net:** Noctalia warns at 20%, then critically at 5% and 2%
  (`home/noctalia.nix`), and UPower hibernates the laptop at 5%.
- **Failed services:** 30 s after the desktop starts, a critical notification appears if any system
  or user service failed (`home/failed-units.nix`); `systemctl --failed` and
  `systemctl --user --failed` list them.
- Sleep works like Fedora's: closing the lid suspends (on battery and on the charger; with an external screen plugged in the laptop keeps running), the power button suspends and holding it powers off. It is plain suspend, so waking is instant; it hibernates by itself at 5% battery (`systemctl hibernate` also works).
- Idle behaviour (Noctalia, `home/noctalia.nix`), with Fedora's timings: after 5 min the screen fades for 5 seconds (any input cancels), then locks and turns off; after 15 min the laptop suspends, on battery and on the charger. Playing video (browser, mpv) holds it off.

## Out of memory

`modules/nixos/oom.nix` runs earlyoom. When less than 10% of RAM is available and less than 20% of swap
is free, it ends the biggest process (SIGTERM, then SIGKILL at half those values) instead of letting the
desktop freeze. It avoids the session (Umbriel, Noctalia, PipeWire, oo7, ...), prefers browser tab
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

## Gaming: Steam

`modules/nixos/gaming.nix` turns on Steam (`programs.steam`, the one exception to the no-FHS rule
in `CLAUDE.md`) with Proton-GE as an extra compatibility tool (pick it per game under Properties →
Compatibility). Games start on the Intel GPU like everything else; to run one on the RTX 3050,
set its launch options (Properties → General → Launch Options) to:

```
nvidia-offload %command%
```

While a game runs, `nvidia-smi` lists it under "Processes"; when nothing uses the card, it
powers off again. Steam's data lives in `~/.local/share/Steam`, outside the config: removing
Steam from the config does not delete it, and the daily `/home` snapshots keep deleted games
for up to 14 days.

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
- Tuning goes in `services.bootvine.settings` (see the comment in the file). Colours are set by
  meaning (`running`, `highlight`, `done`, ...) in `console-palette`; here "running" and the current
  stage/passphrase popup are blue instead of bootvine's yellow. bootvine 0.2 dropped plain colour
  names in `colors.*`, and the build checks the file (`bootvine check`), so a stale key fails CI.

## Secure Boot (lanzaboote)

The boot loader is systemd-boot, installed and signed by
[lanzaboote](https://github.com/nix-community/lanzaboote) (`modules/nixos/boot.nix`). Each
generation becomes one signed file (kernel, initrd and command line together), so with Secure Boot
on, the firmware only starts what your keys signed. The boot menu, the 3-generation limit and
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
| `languages/nix.nix`, `languages/config-files.nix` | nixd (completes this machine's NixOS/home-manager options), nixfmt; JSON/YAML (SchemaStore), TOML, Markdown, shell, Docker, HTML/CSS |
| `optional.nix` | off by default: kulala (HTTP), vim-dadbod-ui (databases) |
| `performance.nix` | Lua loader, byte-compiled config, merged plugin directory |

**Who provides what.** The editor installs only language-agnostic tools: nixd, nixfmt,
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

## Files: Luciole

`home/luciole.nix` installs [Luciole](https://github.com/noctalia-dev/luciole), the Noctalia
project's file manager (native, no GTK/Qt). It is the only file manager.
- **Start it:** `SUPER+E`, or `luciole <folder>` in a terminal. Folders opened from other apps
  (a browser's "show in folder") open in it too.
- **File dialogs:** when an app asks to open or save a file (Firefox's upload or download
  dialog), a Luciole window opens instead of a GTK dialog (Luciole is registered as the
  file-chooser portal in `modules/nixos/desktop.nix`).
- **Drives:** USB drives and SD cards show in the sidebar; click to mount, eject from their menu
  (through udisks).
- **Opening files:** double-click uses the desktop defaults: images → imv, audio/video → mpv,
  PDF → tdf (in a terminal), text → Neovim (in a terminal). Archives open like folders.
- **Settings:** its Settings window; they are saved to `~/.config/luciole/settings.toml`.
  Colours come from Noctalia (its Luciole template writes `~/.config/luciole/colors.toml`).

## Desktop keys and helpers

| Key | Does |
| --- | --- |
| `SUPER+Return` | terminal (Ghostty) |
| `SUPER+E` | file manager (Luciole) |
| `SUPER+Q` | close the window |
| `SUPER+V` / `SUPER+F` | float the window / fullscreen |
| `SUPER+O` | overview of all workspaces (Umbriel); a four-finger swipe up also opens it |
| `SUPER+/` | cheat sheet of every desktop key: the list Umbriel shows when it starts (any key closes it) |
| `SUPER+D` | launcher (Noctalia): apps; `/calc`, `/emo`, `/win`, `/wall`, `/session` switch to maths, emoji, windows, wallpapers, session actions |
| `SUPER+A` | control center (Noctalia): volume, Wi-Fi, Bluetooth, brightness, power profile, night light, media |
| `SUPER+W` | Wallhaven wallpaper browser (Noctalia plugin) |
| `ALT+Tab` | window switcher (Noctalia), most recently used first: hold `ALT`, press `Tab` to move on, release to switch; `SHIFT` goes backwards |
| `SUPER+1`…`SUPER+0` | workspaces 1–10; with `SHIFT`, move the window there |
| three-finger swipe left/right | previous / next workspace |
| `SUPER+L` / `SUPER+Escape` | lock (Noctalia's lock screen) |
| `SUPER` + arrows, or `SUPER+H/J/K` | focus the window left / down / up / right; with `SHIFT` (and `H/J/K/L`), move it |
| `SUPER+CTRL+H/L` / `SUPER+CTRL+K/J` | narrower / wider, shorter / taller (repeats while held) |
| `SUPER`+drag / `SUPER`+right-drag | move a window / resize a tiled one (floating windows resize from their edges) |
| `SUPER+SHIFT+Escape` | session menu (Noctalia): lock, suspend, reboot, shut down, log out. Nothing happens unless you pick one |
| `Print` / `Ctrl+Print` | screenshot of a region / of the whole screen (Noctalia) |
| `SUPER+Print` | region opened in Noctalia's annotation editor (arrows, text, blur) before saving or copying |
| `SUPER+SHIFT+V` | clipboard history (Noctalia) |
| `SUPER+.` | emoji (the launcher's emoji search): copies the emoji; paste it with `Ctrl+V` |
| `SUPER+SHIFT+C` | colour picker: click anywhere, the colour is copied |
| `SUPER+N` | do not disturb on/off (low-battery warnings still show) |
| `XF86AudioPlay/Next/Prev` | media control (Noctalia), sent to the last used player |
| Volume / brightness / mute keys | change the value; Noctalia shows it on screen |
| `SUPER+M` | log out |
| `SUPER+CTRL+Escape` | when a game or remote desktop has taken every key: give them back to the desktop (press again to undo) |

- The bar is Noctalia's (`home/noctalia.nix`): launcher, wallpaper picker, Wallhaven and workspaces on the left, the clock in the middle, and on the right media, tray, notifications, clipboard, Wi-Fi, Bluetooth, volume, brightness, battery, the control center and the session menu. Click a widget for its panel; Noctalia's Settings window (from the launcher or the control center) changes the layout at runtime, on top of what `home/noctalia.nix` sets.
- Notifications are Noctalia's: popups with a history (the bell in the bar).
- Bluetooth is on from boot; turn it off in the control center when you don't need it.
- Login: greetd runs noctalia-greeter (`modules/nixos/greeter.nix`), Noctalia's login screen, in its own small compositor. It opens on `mateus` and the Umbriel session (both can be changed on the screen), with Stylix's font and cursor (set in `greeter.nix`; Stylix has no target for it). Its wallpaper and colours follow the desktop: Noctalia copies them to it at every wallpaper change (see [Wallpapers and colours](#wallpapers-and-colours-wallhaven)). It shows on every screen, and power buttons (suspend, reboot, shut down) sit in a corner. If it ever fails to start, `Ctrl+Alt+F2` gives a text login. After login, Umbriel runs as a systemd user service (`umbriel.service`) that starts the session services (Noctalia, the portals) and stops them when you log out.
- Browser: Firefox (`home/session.nix`), with telemetry, studies, Pocket and sponsored content switched off and uBlock Origin installed by policy (Firefox fetches it from addons.mozilla.org and keeps it updated); `about:policies` shows what is set. It keeps cookies and history like a normal Firefox, and Firefox Sync works.
- The lock screen is Noctalia's (`SUPER+L`, `SUPER+Escape`, after 5 idle minutes and before every suspend): it answers `loginctl lock-session` and locks before the lid or the power button suspends the laptop. It checks your password through the `login` PAM service, the same as the login screen, so the keyring stays unlocked. If it ever froze: `Ctrl+Alt+F2`, log in, run `systemctl --user restart noctalia` (a new lock screen can take over from a crashed one), lock again, then `Ctrl+Alt+F1`.
- The compositor is Umbriel (`home/umbriel.nix`, written to `~/.config/umbriel/config.toml`). Every workspace tiles (`"dwindle"`): every window shares the screen, each new one splitting the focused one, so all stay visible together. `umbriel msg workspace-set-layout scrolling` turns the current workspace into a scrolling strip by hand (each window a column of its own width) until the next login; `dwindle` switches it back. Windows have 1px frames, square corners and Umbriel's default animations. Its window-frame colours come from Noctalia's Umbriel template (`~/.config/umbriel/noctalia.toml`). `umbriel config validate` checks the config by hand; `umbriel windows` lists open windows and their app ids.
- Keyboard: US with accents on `AltGr` (right Alt): `AltGr+,` = ç, `AltGr+'` then a vowel = á, `AltGr+~` then a = ã. Plain `'` and `"` still type at once.
- Monitors (`output` in `home/umbriel.nix`): the panel at 1920x1080 and 120 Hz, its workspaces side by side (so the three-finger swipe is sideways). An external screen (HDMI or USB-C) turns on at its highest refresh rate, to the **left** of the panel. Umbriel has no "left of" setting, so this uses fixed positions for a 1920-wide external screen: for a wider one, change the panel's `position` x to its width. `umbriel outputs` lists names and modes. When it is unplugged, its windows move to the panel. The panel is never switched off, so the laptop is always usable. With a screen plugged in, closing the lid does not suspend (systemd treats that as docked); unplug first, or use the session menu.
- Terminal tools started as `ghostty --class=tui.<name>` float centred instead of tiling, and so does Noctalia's Settings window (`window_rule` in `home/umbriel.nix`).
- Password prompts for apps that need administrator rights come from Noctalia (`shell.polkit_agent`).
- Portals (`modules/nixos/desktop.nix`): Umbriel's own portal handles screenshots, screen sharing (with its own window/screen picker) and global shortcuts; open/save dialogs are Luciole; secrets are oo7. There is no GTK portal.
- No Qt theme and no `nvidia-settings`: nothing installed uses Qt, and `nvidia-smi` shows the GPU's state in a terminal.
- Night light is in Noctalia's control center (or `noctalia msg nightlight-toggle`).
- The audio visualizer (media in the bar and the control center) runs at 120 frames per second,
  the laptop screen's refresh rate (`audio.spectrum_frame_rate` in `home/noctalia.nix`).
- Weather (Noctalia, `home/noctalia.nix`): `location.address = "Mendes, RJ"`, in metric units. It shows in the control center's Weather tab. Noctalia turns the address into coordinates through its own server (`api.noctalia.dev`); the forecast comes from Open-Meteo. To send nothing to Noctalia's server, replace `address` with `latitude`/`longitude`.
- Optional, off by default, in `home/desktop-extras.nix`: `my.desktop.screenRecorder.enable`, wf-recorder on `SUPER+SHIFT+R`. It records a region and encodes on the CPU, so it works with the NVIDIA hybrid setup.

## Secrets: oo7

`modules/nixos/secrets.nix` makes [oo7](https://github.com/linux-credentials/oo7) the only Secret
Service. The keyring unlocks with your login password (greetd's PAM service includes `login`, which has pam_oo7). The CLI is `oo7-cli` (store / lookup /
search / delete). gnome-keyring is forced off. Verification steps, gaps and the fallback are in
`docs/oo7-notes.md`.

## Secrets in the repo: sops-nix

`modules/nixos/sops.nix` decrypts `secrets/secrets.yaml` at boot into `/run/secrets` (in memory,
gone at shutdown) and links each secret where it belongs:

- `ssh/id_ed25519`, the SSH key: `~/.ssh/id_ed25519` is a link to `/run/secrets/ssh/id_ed25519`,
  readable only by you. Its public half is plain text in `home/git.nix`.
- `nix-access-tokens`, a GitHub token (fine-grained, public repositories read-only, no
  permissions), added to Nix's settings with `!include`, so it never enters the Nix store.
  Without it GitHub allows 60 anonymous API requests an hour per IP address, and
  `nix flake update` keeps old versions ("API rate limit exceeded … using cached version") when
  they run out. It expires: make a new one on GitHub and replace it with the sops command below.
  `nix config show access-tokens` shows whether Nix reads it (don't paste its output anywhere).
- `wallhaven-api-key`, optional: your key from wallhaven.cc (Settings → Account → API Key) for
  the Wallhaven browser (`SUPER+W`). Add the line `wallhaven-api-key: <key>` with the sops command
  below, commit, then `nrs`. Nothing is set up until that line exists (`modules/nixos/sops.nix`
  checks for it, since key names in the file aren't encrypted). sops-nix then writes a small
  Noctalia settings file, readable only by you, to `/run/secrets/rendered/noctalia-wallhaven.toml`,
  and `home/noctalia.nix` links it as `~/.config/noctalia/wallhaven-api-key.toml`. Noctalia merges
  every `*.toml` there, so the key reaches the plugin without entering the Nix store. Restart
  Noctalia (`systemctl --user restart noctalia`) or log in again to load it.

More about the key and editing:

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
- **Locking before sleep:** Noctalia holds suspend back until its lock screen is up (a logind
  sleep delay), so the desktop never shows on resume.
- **Login screen:** runs as its own `greeter` user, Wayland only (no X server behind it).
- **CI:** read-only token, GitHub Actions pinned to commits, no credentials left in the checkout.
- Also: Secure Boot with your own keys (lanzaboote), full-disk encryption (LUKS), nftables
  firewall, rootless Podman, oo7 as the only keyring, and Firefox with telemetry off and uBlock Origin.


## Post-quantum cryptography

A future quantum computer could break today's public-key cryptography (X25519, Ed25519, RSA).
The urgent part is **encryption**: data encrypted now can be recorded and decrypted later.
Signatures only matter once such a computer exists. Where this config stands:

| What | Key / algorithm | Post-quantum? |
| --- | --- | --- |
| Disk (LUKS) | AES-256-XTS with your passphrase (Argon2id) | Yes: symmetric, 256-bit keys stay safe |
| `secrets/age-key.txt.age` (key backup) | age with a passphrase (scrypt + ChaCha20) | Yes: symmetric |
| SSH connections (GitHub, servers) | key exchange `mlkem768x25519` / `sntrup761x25519` only (`home/jujutsu.nix`) | Yes: hybrid ML-KEM / NTRU Prime + X25519 |
| Firefox (HTTPS) | X25519MLKEM768, on by default in Firefox | Yes, with sites that support it |
| `secrets/secrets.yaml` (sops) | age X25519 key `age1z7v3…` in `.sops.yaml` | **No**: move it to a post-quantum key (below) |
| SSH key (`id_ed25519`), commit signing | Ed25519 | No: signatures only (see below) |
| Secure Boot keys (sbctl) | RSA-2048 | No: UEFI firmware only accepts RSA; signatures only |

SSH refuses servers that offer no post-quantum key exchange. For one that doesn't, allow a
classic exchange for that command: `ssh -o KexAlgorithms=curve25519-sha256 host`.

The SSH key stays Ed25519 for now. OpenSSH 10.6 can make a post-quantum hybrid key
(`ssh-keygen -t mldsa44-ed25519`, ML-DSA-44 + Ed25519; signing with it works), but GitHub doesn't
accept it yet (only Ed25519, ECDSA, RSA and security keys), so it couldn't be used to push or to
show commits as verified. A key only signs, so a future quantum computer can't use it to read recorded traffic;
switch once GitHub accepts the new type.

### Move the secrets to a post-quantum age key

age 1.4 makes post-quantum hybrid keys (ML-KEM-768 + X25519, starting `age1pq1`) by default, and
sops and sops-nix read them. Do this on the laptop, in `~/Code/nix-config`:

1. Make the new key, readable only by root. It prints the public `age1pq1…` key (not secret):

   ```bash
   sudo nix shell nixpkgs#age --command sh -c 'umask 077 && age-keygen -o /var/lib/sops-nix/key-pq.txt'
   ```

2. In `.sops.yaml`, set `age:` to both keys, old first, separated by a comma:
   `age: age1z7v3…,age1pq1…`. Then encrypt the secrets for both (sops uses the old key to read
   them):

   ```bash
   sudo SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt nix shell nixpkgs#sops --command sops updatekeys -y secrets/secrets.yaml
   ```

3. Make the new key the one sops-nix uses, rebuild, and check the SSH key still appears:

   ```bash
   sudo mv /var/lib/sops-nix/key-pq.txt /var/lib/sops-nix/key.txt
   ```

   ```bash
   nrs
   ```

   ```bash
   ssh-keygen -lf ~/.ssh/id_ed25519
   ```

4. Remove the old key from `.sops.yaml` (leave only `age1pq1…`) and encrypt again, now with the
   new key:

   ```bash
   sudo SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt nix shell nixpkgs#sops --command sops updatekeys -y secrets/secrets.yaml
   ```

5. Lock a copy of the new key with your passphrase for reinstalls (it asks for the passphrase
   twice), replacing the old copy:

   ```bash
   sudo cat /var/lib/sops-nix/key.txt | nix shell nixpkgs#age --command age -p -o secrets/age-key.txt.age
   ```

6. Commit `.sops.yaml`, `secrets/secrets.yaml` and `secrets/age-key.txt.age`.

Old versions of `secrets/secrets.yaml` stay in git history, encrypted to the old X25519 key. To
be safe against someone who saved them, also replace the secrets themselves: a new GitHub token,
and a new SSH key (`ssh-keygen -t ed25519`, then update it on GitHub and in `home/git.nix`).
## Working on this repo (devenv)

The repo has its own devenv (`devenv.nix`), loaded by direnv when you `cd` into it. Run
`direnv allow` once in `~/Code/nix-config`; the first load creates `devenv.lock` (commit it, so
the tools stay pinned until you run `devenv update`). It gives:

- `nil` (`nil diagnostics <file>`), `nixfmt` (the formatter CI checks with), `sops` and
  `age` (secrets), `actionlint` (the CI workflow) and `shellcheck` (`scripts/`).
- `nix-fmt`: formats every tracked `.nix` file (`nix-fmt --check` is CI's check).
- `flake-check`: `nix flake check --no-build`, the same evaluation CI runs.
- `stylix-scheme`: makes Stylix's colours again from the first wallpaper (`stylix.image`), e.g. to
  go back to them; normally Noctalia writes them at every wallpaper change.

Neovim needs none of this for Nix files: it ships its own nixd and nixfmt. nixd evaluates this
flake (from `~/Code/nix-config`, where nh rebuilds from), so in any Nix file it completes and
documents package names and every NixOS and home-manager option of `g15` (`K` shows an option's
docs). The first completion after Neovim starts is slow while it evaluates; while the flake has an
error, option completion stops until it is fixed.

## Nix builds

Builds run at idle CPU and disk priority (`nix.daemonCPUSchedPolicy` / `daemonIOSchedClass` in
`modules/nixos/nix.nix`), so the desktop stays usable while something compiles.

## Wallpapers and colours (Wallhaven)

- **Wallhaven:** `SUPER+W`, or the photo button in the bar after the wallpaper picker, opens
  Noctalia's Wallhaven plugin: search [wallhaven.cc](https://wallhaven.cc) by tag, filter, pick an
  image and drag the crop box to fit the screen. It is saved to `~/Pictures/Wallpapers` and set on
  every screen. Without an API key only safe-for-work results are offered; to add one (a higher
  rate limit and the NSFW filter), see `wallhaven-api-key` under
  [Secrets in the repo](#secrets-in-the-repo-sops-nix).
- **Colours follow the wallpaper** (`theme.source = "wallpaper"` in `home/noctalia.nix`): every
  time the wallpaper changes, Noctalia makes a new palette from it and applies it to the bar,
  panels, notifications and lock screen, and writes it for Umbriel's window frames
  (`~/.config/umbriel/noctalia.toml`), Luciole (`~/.config/luciole/colors.toml`) and Ghostty
  (`~/.config/ghostty/themes/noctalia-wallpaper`, included by `home/session.nix`; open terminals
  reload). The first wallpaper is still the night Great Wave. Also:
  - **Neovim:** `home/noctalia-templates/nvim-palette.lua` becomes
    `~/.local/state/nvim/noctalia-palette.lua`; every open Neovim reloads it at once (Noctalia
    sends it `SIGUSR1`, `home/editor/neovim/ui.nix`), the status line included. Without that
    file (before the first change) Neovim uses Stylix's colours, which Noctalia made from the first
    wallpaper.
  - **GTK** (Firefox's and Ghostty's menus and dialogs): Noctalia's own GTK templates write
    `~/.config/gtk-{3,4}.0/noctalia.css`, which Stylix's `gtk.css` imports (`home/session.nix`).
    Windows opened after the change get the new colours.
  - **Firefox:** the Pywalfox extension (installed by policy, like uBlock Origin) colours the
    toolbars, tabs and new-tab page from `home/noctalia-templates/pywalfox.json`. The first time:
    open Firefox once, then it updates by itself at every change. If it stays grey, open the
    Pywalfox button and press "Fetch Pywal colors".
  - **Login screen:** Noctalia copies the wallpaper and palette to the greeter at every change
    (`shell.greeter_sync.auto_sync`), without a password prompt (`passwordless-sync-users` in
    `modules/nixos/greeter.nix`). On a fresh install the login screen has the greeter's default
    colours until the first wallpaper change (or a sync from the "Noctalia Greeter" part of
    Noctalia's settings).
  - Terminal colours (`theme.terminal_colors = "standard"`) keep their usual hues (red is red,
    green is green), tinted towards the wallpaper, so Neovim's and the shell's colours still mean
    the same thing.
- **Stylix follows too:** Noctalia also writes the palette as Stylix's colour scheme into this
  repo (`modules/nixos/stylix-scheme.json`, in `~/Code/nix-config`). bootvine and the text
  console run before the session, so they can't change live: they take the new colours at the
  next `nrs`. The file shows up as changed in `jj st`; commit it when you like the colours (or
  `jj restore modules/nixos/stylix-scheme.json` to drop them).
- **The plugin itself** comes from Noctalia's official plugins repository, pinned as the
  `noctalia-plugins` input in `flake.nix` and read from the Nix store: Noctalia never clones or
  updates plugins by itself (`plugins.auto_update = "none"`). `nix flake update noctalia-plugins`
  updates it; it needs a Noctalia that supports the plugin's API level. It runs `python3` and
  ImageMagick, which are on Noctalia's PATH only.
- **Back to fixed colours:** remove the `theme.source` line in `home/noctalia.nix`; Noctalia then
  uses Stylix's palette again (and passes it on through the same templates).

## The Noctalia stack: where it comes from

The programs (Noctalia, noctalia-greeter, Umbriel with its portal, Luciole) are the **releases
packaged in nixpkgs**, downloaded ready-built from cache.nixos.org, so a rebuild compiles none of
them. The Noctalia project's flakes (`noctalia`, `noctalia-greeter`, `umbriel`,
`xdg-desktop-portal-umbriel`, `luciole` in `flake.nix`) stay only for their modules (the
options in `home/noctalia.nix`, `home/umbriel.nix`, `home/luciole.nix`,
`modules/nixos/greeter.nix`, `modules/nixos/desktop.nix`), and each module's `package` is set to
`pkgs.<name>`.

- **Versions:** they move when nixpkgs moves (`nix flake update nixpkgs`), and follow releases,
  not each project's latest commit, so a fix merged upstream arrives with the next release.
  `nix flake update noctalia` (etc.) only updates a module. If a module ever needs an option the
  packaged release does not have yet, CI fails (Umbriel's and Noctalia's config checks, the
  greeter test) before the laptop sees it.
- **Luciole:** the nixpkgs build draws thumbnails and icons with the usual gdk-pixbuf/librsvg; the
  flake's own build used glycin's sandboxed image loaders (and compiled librsvg locally for them).
- **Back to the flakes' builds:** remove the `package = pkgs.…` lines (and `portalPackage` in
  `desktop.nix`, and use the flake's Luciole package in its portal list); the modules then
  install their own flake's package, compiled on this machine.

## Binary caches

Only `cache.nixos.org` is used. `accept-flake-config = false` in `modules/nixos/nix.nix`
stops flakes from adding their own substituters, which is what keeps the Cachix caches of the
bootvine and lanzaboote flakes out. To add a cache on purpose, set `extra-substituters` and `extra-trusted-public-keys` there. To
use none at all, set `substituters = [ ]`; everything, including the kernel, is then compiled
locally.

## Testing

Testing happens in **CI** (`.github/workflows/ci.yml`), on every pull request and every push to
`main`. Changes go through a pull request, and it is merged only when CI passes. When only
documentation changed (any `*.md` file, `docs/`, `LICENSE`), CI still reports, but skips the
build and tests below: nothing the system is built from changed. Anything else, or a run started
by hand from the Actions tab, gets all of it. On a pull request a new push cancels the older
run; on `main` every merge finishes its own run, so a docs-only merge can't cancel the full run
of the change merged before it. CI runs:

1. the nixfmt formatting check
2. `nix flake check`: evaluates the whole NixOS and home-manager configuration
3. Umbriel's own check (`umbriel config validate`) of the generated `config.toml`: an unknown key,
   a wrong action name or a bad value fails CI
4. the login screen: noctalia-greeter with the laptop's config on a headless sway (software
   OpenGL); it must still be running after a few seconds and must have drawn its screen
5. the desktop shell: Noctalia with the laptop's config, palette and wallpaper on a headless
   sway (software OpenGL, since the runner has no GPU); it must stay up, report its bar as
   visible and draw a real screen
6. the full system build, the same `nix build` the laptop runs; it also checks Noctalia's
   settings with `noctalia config validate`, so a wrong key fails CI

Updates are done by hand on the laptop, when you want them: `nix flake update` (or
`nix flake update <input>` for one input), `forecast`, `nrs`, then commit and push. CI tests the
push to main like any other change.

`forecast` (nix-forecast) says how much of the updated system cache.nixos.org already has. Around
92% is normal: the rest is small files that are always made here (patches, scripts, templates,
the wallpaper, your secrets file) and this config's own packages (bootvine, lanzaboote). If the
number drops well below that, nixpkgs moved ahead of its build farm and `nrs` would compile big
packages on the laptop. Then undo the update (`git checkout flake.lock`) and try again in a day.

Results show up on the pull request ("Checks") and under the repository's Actions tab.

There are no automated tests of the running machine. After a switch, `systemctl --failed` and
`systemctl --user --failed` show services that did not start.

## License

GPL-3.0, see [LICENSE](LICENSE).
