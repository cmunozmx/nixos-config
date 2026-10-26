#!/usr/bin/env bash
# Symlink stow packages into $HOME. Dry-run by default: pass --apply to link.
# Existing real files are never overwritten: back them up first (--backup).
set -euo pipefail
cd "$(dirname "$0")/../stow"
mode=(-n -v); [[ "${1:-}" == "--apply" ]] && mode=(-v)

if [[ "${1:-}" == "--backup" ]]; then
  for f in $(find . -mindepth 2 -type f | sed 's#^\./[^/]*/##'); do
    t="$HOME/$f"
    [[ -e "$t" && ! -L "$t" ]] && mv -v "$t" "$t.pre-stow"
  done
  exit 0
fi

stow "${mode[@]}" -t "$HOME" */
