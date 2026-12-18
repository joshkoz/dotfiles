#!/usr/bin/env bash
# Mount ~/work into the dev VM read-only, with the folders VM agents write to mounted read-write on
# top. Run on the HOST with the VM stopped (create.sh calls it); safe to re-run, it replaces any
# existing work shares. Usage: incus/dev-vm/work-mounts.sh [name]   (default: dev)
#
# The host runs and loads things from ~/work: scripts/ (systemd units, ~/.local/bin links),
# .claude/ (skills and settings), AGENTS.md, docs/agents/ and the git hooks. A VM that could write
# those could get code run on the host, so they stay read-only and get changed from the host.
# VM agents write docs/ (minus docs/agents/), memory/ and scratch/.
#
# Each folder is its own virtiofs share. A read-only share is a read-only bind mount on the host,
# so even root in the VM can't remount it writable. The shares need raw.idmap "both 1000 1000"
# (create.sh sets it), and every source must be under ~/work, the only ~/work path the restricted
# project allows (nixos-config modules/incus.nix).
set -euo pipefail

name="${1:-dev}"
work="$HOME/work"
vm_work=/home/joshua/work

state="$(incus list "^${name}\$" -c s -f csv)"
[[ -n $state ]] || { echo "no instance '$name'" >&2; exit 1; }
[[ $state == STOPPED ]] || { echo "'$name' is $state: stop it first (incus stop $name)" >&2; exit 1; }

# device         folder under ~/work   read-only
shares=(
	"work          .                     true"
	"work-docs     docs                  false"
	"work-agents   docs/agents           true"
	"work-memory   memory                false"
	"work-scratch  scratch               false"
)

for share in "${shares[@]}"; do
	read -r _ rel _ <<<"$share"
	[[ -d $work/$rel ]] || { echo "missing $work/$rel" >&2; exit 1; }
done
for dev in $(incus config device list "$name" -f csv | cut -d, -f1); do
	if [[ $dev == work || $dev == work-* ]]; then incus config device remove "$name" "$dev" >/dev/null; fi
done
for share in "${shares[@]}"; do
	read -r dev rel ro <<<"$share"
	if [[ $rel == . ]]; then src=$work dst=$vm_work; else src=$work/$rel dst=$vm_work/$rel; fi
	incus config device add "$name" "$dev" disk source="$src" path="$dst" readonly="$ro" >/dev/null
	printf '  %-13s %-34s %s\n' "$dev" "$dst" "$([[ $ro == true ]] && echo read-only || echo read-write)"
done
