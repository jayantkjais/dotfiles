#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT

# Load dot's functions without dispatching a setup command for the real machine.
sed '$d' "$root/dot" > "$scratch/dot"
# shellcheck disable=SC1091
source "$scratch/dot"
is_macos() { return 1; }

for profile in .bash_profile .bash_login .profile; do
  export HOME="$scratch/home-$profile"
  mkdir -p "$HOME/.config/dotfiles"
  cp "$root/home/.config/dotfiles/env.sh" "$HOME/.config/dotfiles/env.sh"
  printf 'export EXISTING_SETTING=kept\n' > "$HOME/$profile"
  printf '%s\n' "$SHELL_HOOK" > "$HOME/.bashrc"

  if check_shell; then
    printf 'check_shell accepted an unconfigured %s\n' "$profile" >&2
    exit 1
  fi
  install_shell
  install_shell
  check_shell

  [[ "$(grep -cxF "$SHELL_HOOK" "$HOME/$profile")" = 1 ]]
  grep -qxF 'export EXISTING_SETTING=kept' "$HOME/$profile"
  [[ "$profile" = .bash_profile || ! -e "$HOME/.bash_profile" ]]
  [[ "$profile" = .bash_login || ! -e "$HOME/.bash_login" ]]

  # shellcheck disable=SC2016 # expanded by the fresh shell
  env -i HOME="$HOME" PATH=/usr/bin:/bin BASH_ENV= /bin/bash --noprofile -c '
    source "$HOME/$1"
    case "$PATH" in "$HOME/.local/bin:"*) ;; *) exit 1;; esac
  ' bash "$profile"
done
