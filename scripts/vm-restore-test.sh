#!/usr/bin/env bash
# Run INSIDE the throwaway VM (README, install section D): restores the SSH key the way a real
# reinstall does (age passphrase -> age key -> SSH key from secrets/secrets.yaml) and checks it
# against GitHub. Everything stays in the VM's home folder, which is deleted with the VM.
#
# No sudo on purpose: a `sudo` in a pipe next to a passphrase prompt makes both read the
# keyboard at once, and the passphrase gets split between them.
set -euo pipefail
cd "$(dirname "$0")/../secrets"

echo "== 1. Enter the AGE passphrase (the one in your password manager)"
nix shell nixpkgs#age --command age --decrypt -o ~/age-key.txt age-key.txt.age
chmod 600 ~/age-key.txt
nix shell nixpkgs#age --command age-keygen -y ~/age-key.txt
echo "   must match the age1... key in .sops.yaml"

echo "== 2. SSH key from secrets.yaml"
(umask 077 && SOPS_AGE_KEY_FILE=~/age-key.txt nix shell nixpkgs#sops --command \
  sops --decrypt --extract '["ssh"]["id_ed25519"]' secrets.yaml > ~/test_key)
ssh-keygen -lf ~/test_key
echo "   must match: ssh-keygen -lf ~/.ssh/id_ed25519 on the laptop"

echo "== 3. GitHub: enter the SSH KEY passphrase, answer yes to the host key"
# ssh -T exits 1 even on success (GitHub has no shell); the "Hi <user>!" line is what counts.
ssh -i ~/test_key -o IdentitiesOnly=yes -T git@github.com || true
