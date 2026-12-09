#!/usr/bin/env bash
# Hourly restic backup of notes to the NAS: everything under ~/vaults and ~/Pictures (screenshots,
# wallpapers, drawings; restic dedups, so hourly runs only add new images), plus the files the ~/work
# repo tracks or would track (its .gitignore allowlist), so uncommitted edits are covered too.
# Skips quietly when the NAS isn't mounted.
set -euo pipefail

nas="/mnt/NAS"
export RESTIC_REPOSITORY="${RESTIC_REPOSITORY:-${nas}/backups/restic-$(uname -n)}"
export RESTIC_PASSWORD_FILE="${RESTIC_PASSWORD_FILE:-${HOME}/.config/restic/password}"

if ! mountpoint -q "$nas"; then
  echo "NAS not mounted, skipping backup" >&2
  exit 0
fi

list="$(mktemp)"
trap 'rm -f "$list"' EXIT

for dir in "${HOME}/vaults" "${HOME}/Pictures"; do
  if [ -d "$dir" ]; then
    printf '%s\0' "$dir" >>"$list"
  fi
done

if git -C "${HOME}/work" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git -C "${HOME}/work" ls-files -z --cached --others --exclude-standard \
    | while IFS= read -r -d '' f; do
        if [ -e "${HOME}/work/${f}" ]; then
          printf '%s\0' "${HOME}/work/${f}"
        fi
      done >>"$list"
fi

restic backup --host "$(uname -n)" --tag notes --files-from-raw "$list"

restic forget --host "$(uname -n)" --tag notes \
  --keep-hourly 48 --keep-daily 30 --keep-monthly 12 --prune
