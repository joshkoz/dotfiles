#!/usr/bin/env bash
# Point the dev VM's repos at the host's read-only git mirrors for fetching. Run on the HOST with the
# VM running and the `git` share mounted at /mnt/git (create.sh adds it); safe to re-run.
# Usage: incus/dev-vm/git-remotes.sh [name] [--no-push]   (default: dev)
#
# The mirrors (~/.local/share/dev-vm-git on the host, refreshed by factory-github-sync.timer in the
# private work repo) are fetched with the host's gh login, so `git fetch` in the VM needs no
# credential. Pushes keep going straight to GitHub (through the forwarded agent) until --no-push,
# which sets a push URL that fails with a pointer to the host's push requests instead.
set -euo pipefail

name=dev no_push=0
for arg in "$@"; do
	case $arg in
	--no-push) no_push=1 ;;
	*) name=$arg ;;
	esac
done

incus exec "$name" --user 1000 --group 1000 --env HOME=/home/joshua --cwd /home/joshua -- \
	bash -s "$no_push" <<'VM'
set -euo pipefail
no_push=$1
for dir in ~/code/*/; do
	repo=$(basename "$dir")
	[[ -d $dir/.git && -d /mnt/git/$repo.git ]] || continue
	url=$(git -C "$dir" remote get-url origin 2>/dev/null) || continue
	push=$(git -C "$dir" remote get-url --push origin)
	[[ $push == git@github.com:* ]] || push=$(git -C "/mnt/git/$repo.git" config remote.origin.url |
		sed -E 's#^https://github.com/#git@github.com:#')
	(( no_push )) && push="no-push: ask the host with a factory-github push request"
	git -C "$dir" remote set-url origin "file:///mnt/git/$repo.git"
	git -C "$dir" remote set-url --push origin "$push"
	git -C "$dir" fetch -q origin
	printf '  %-18s fetch /mnt/git/%s.git, push %s\n' "$repo" "$repo" "$push"
done
VM
