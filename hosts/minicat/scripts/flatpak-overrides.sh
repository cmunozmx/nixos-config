#!/usr/bin/env bash
# Re-apply flatpak permission overrides (same permissions as the old system).
# Files in flatpak/overrides/<app-id> are the raw keyfiles Flatseal writes.
set -euo pipefail
src="$(dirname "$0")/../flatpak/overrides"
dst="$HOME/.local/share/flatpak/overrides"
mkdir -p "$dst"
for f in "$src"/*; do
  install -m 644 "$f" "$dst/$(basename "$f")"
  echo "applied override: $(basename "$f")"
done
