#!/usr/bin/env bash
set -euo pipefail

REMOTE="jbiggs@10.0.30.202:/mnt/swimming-pool/plex/music/"
LOCAL="$HOME/Music/Library"

mkdir -p "$LOCAL"

rsync \
  --archive \
  --verbose \
  --compress \
  --progress \
  --delete \
  --exclude='.DS_Store' \
  --exclude='desktop.ini' \
  --exclude='.Spotlight-V100' \
  --exclude='.Trashes' \
  "$REMOTE" "$LOCAL"
