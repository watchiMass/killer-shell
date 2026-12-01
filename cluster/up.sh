#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
key_dir="${repo_root}/.vagrant/killer-shell"
private_key="${key_dir}/id_ed25519"

mkdir -p "$key_dir"
chmod 700 "$key_dir"
if [[ ! -s "$private_key" ]]; then
  ssh-keygen -q -t ed25519 -N "" -C "killer-shell-vagrant-lab" -f "$private_key"
fi

cd "$repo_root"
exec vagrant up "$@"
