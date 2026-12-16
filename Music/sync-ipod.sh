#!/usr/bin/env bash
set -euo pipefail

# Syncs the artists listed in sync-artists.txt from the local library to the iPod.
# Artists on the iPod that are no longer listed are removed.

SRC="$HOME/Music/Library"
DEST="${IPOD:-/Volumes/IPOD}/Library"
LIST="$HOME/Music/sync-artists.txt"

DRY_RUN=""
if [[ "${1:-}" == "-n" || "${1:-}" == "--dry-run" ]]; then
  DRY_RUN="--dry-run"
  echo "*** DRY RUN — no files will be changed ***"
fi

[[ -d "$SRC" ]] || { echo "Source library not found: $SRC" >&2; exit 1; }
[[ -f "$LIST" ]] || { echo "Artist list not found: $LIST" >&2; exit 1; }
[[ -d "$(dirname "$DEST")" ]] || { echo "iPod not mounted at $(dirname "$DEST")" >&2; exit 1; }

# Read the list, dropping comments, blank lines and surrounding whitespace.
artists=()
while IFS= read -r line; do
  line="${line%%#*}"
  line="${line#"${line%%[![:space:]]*}"}"
  line="${line%"${line##*[![:space:]]}"}"
  [[ -n "$line" ]] && artists+=("$line")
done < "$LIST"

(( ${#artists[@]} )) || { echo "No artists listed in $LIST" >&2; exit 1; }

# Bail out before touching anything if the list references artists we don't have.
missing=()
for a in "${artists[@]}"; do
  [[ -d "$SRC/$a" ]] || missing+=("$a")
done
if (( ${#missing[@]} )); then
  echo "Not in $SRC:" >&2
  printf '  %s\n' "${missing[@]}" >&2
  exit 1
fi

mkdir -p "$DEST"

# FAT32 has no perms/ownership and 2-second timestamp granularity, so sync
# recursively with times only and a matching modify window.
RSYNC_OPTS=(
  --recursive
  --times
  --modify-window=2
  --human-readable
  --verbose
  --progress
  --delete
  --exclude='.DS_Store'
  --exclude='._*'
  --exclude='desktop.ini'
  --exclude='.Spotlight-V100'
  --exclude='.Trashes'
)

echo "Syncing ${#artists[@]} artists -> $DEST"
for a in "${artists[@]}"; do
  echo
  echo "==> $a"
  rsync ${DRY_RUN:+"$DRY_RUN"} "${RSYNC_OPTS[@]}" "$SRC/$a/" "$DEST/$a/"
done

# Remove artists on the iPod that are no longer in the list.
echo
while IFS= read -r -d '' dir; do
  name="$(basename "$dir")"
  [[ "$name" == ._* ]] && continue
  for a in "${artists[@]}"; do
    [[ "$a" == "$name" ]] && continue 2
  done
  echo "Removing unlisted artist: $name"
  [[ -n "$DRY_RUN" ]] || rm -rf "$dir"
done < <(find "$DEST" -mindepth 1 -maxdepth 1 -type d -print0)

echo
echo "Done."
