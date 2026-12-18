#!/usr/bin/env bash
# Build the dev VM from scratch. Run on the HOST as joshua (needs the `incus` group; works in my
# restricted Incus project). Usage: incus/dev-vm/create.sh [name]   (default: dev)
#
# - Arch cloud image, 12 vCPU / 24 GiB / 200 GiB, fixed IP on incusbr0 (ssh alias `dev`)
# - dotfiles mounted read-only at /mnt/dotfiles, ~/work at the same path (read-only apart from
#   docs/, memory/ and scratch/: work-mounts.sh), the host's git mirrors read-only at /mnt/git;
#   nothing else from the host
# - commits signed with the VM's own signing-only key (signing-key.sh); no GitHub credential and no
#   agent forwarding: fetches come from the host's mirrors, pushes go through the host
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
dotfiles="$(cd "$here/../.." && pwd)"
name="${1:-dev}"
ip="${DEV_VM_IP:-10.77.0.10}"
image="images:archlinux/cloud"

if incus info "$name" >/dev/null 2>&1; then
	echo "instance '$name' already exists (delete it first: incus delete --force $name)" >&2
	exit 1
fi

pubkey="$(git config --file "$dotfiles/git/.gitconfig" user.signingkey)"
[[ $pubkey == ssh-* ]] || { echo "no SSH public key in git/.gitconfig" >&2; exit 1; }
userdata="$(sed "s|@SSH_PUBKEY@|$pubkey|" "$here/cloud-init.yaml")"

echo "==> creating $name from $image"
incus init "$image" "$name" --vm \
	-c limits.cpu=12 \
	-c limits.memory=24GiB \
	-c security.secureboot=false \
	-c boot.autostart=true \
	-c snapshots.schedule="0 12 * * *" \
	-c snapshots.expiry=7d \
	-c cloud-init.user-data="$userdata" \
	-c raw.idmap="both 1000 1000" \
	-d root,size=500GiB # headroom: btrfs quota also counts snapshot CoW, not just guest usage
incus config device override "$name" eth0 ipv4.address="$ip"
incus config device add "$name" dotfiles disk source="$dotfiles" path=/mnt/dotfiles readonly=true >/dev/null
# ~/work at the same path: one shared brain for host and VM agents, read-only apart from the
# folders VM agents write. Needs ~/work in the project's restricted.devices.disk.paths (nixos-config
# modules/incus.nix). raw.idmap above is what makes the read-write shares writable: without an
# idmap, incus starts each share's virtiofsd with --translate-uid=forbid-guest for every guest uid,
# so reads work and every create fails with "Input/output error". The project allows mapping only
# uid/gid 1000. Files the VM creates get host gid 1000 (the joshua group); harmless.
"$here/work-mounts.sh" "$name"
# The host's git mirrors, read-only: the VM fetches from them and holds no GitHub credential
# (work repo scripts/factory-github; git-remotes.sh points cloned repos at them).
mkdir -p "$HOME/.local/share/dev-vm-git"
incus config device add "$name" git disk source="$HOME/.local/share/dev-vm-git" path=/mnt/git readonly=true >/dev/null

echo "==> starting"
incus start "$name"
until incus exec "$name" -- true >/dev/null 2>&1; do sleep 2; done
incus exec "$name" -- cloud-init status --wait >/dev/null || true

echo "==> using the host's pacman mirrors (the image defaults to a slow US mirror)"
incus file push /etc/pacman.d/mirrorlist "$name/etc/pacman.d/mirrorlist"

echo "==> trusting GitHub's host keys (copied from the host's known_hosts)"
ssh-keygen -F github.com -f ~/.ssh/known_hosts | grep -v '^#' |
	incus exec "$name" -- tee -a /etc/ssh/ssh_known_hosts >/dev/null

echo "==> provisioning"
incus exec "$name" -- bash /mnt/dotfiles/incus/dev-vm/provision.sh

echo "==> port-forward key (dev-vm-ports.service): forwards only, from the host only, no 1Password"
# Its own key so the login-time tunnel never asks 1Password (locked at boot). Ports come from the
# service file (private work repo), so the two lists can't drift apart.
ports_unit="$HOME/work/scripts/dev-vm/dev-vm-ports.service"
if [[ -f $ports_unit ]]; then
	[[ -f ~/.ssh/dev-vm-ports ]] ||
		ssh-keygen -q -t ed25519 -N "" -C "dev-vm-ports (port forwards only)" -f ~/.ssh/dev-vm-ports
	host_ip="$(incus network get incusbr0 ipv4.address 2>/dev/null | cut -d/ -f1)"
	opts="from=\"${host_ip:-10.77.0.1}\",restrict,port-forwarding,command=\"/usr/bin/false\""
	for p in $(grep -oE -- '-L [0-9]+:localhost:[0-9]+' "$ports_unit" | awk -F: '{print $3}'); do
		opts+=",permitopen=\"localhost:$p\""
	done
	echo "$opts $(cut -d' ' -f1,2 ~/.ssh/dev-vm-ports.pub) dev-vm-ports (port forwards only)" |
		incus exec "$name" --user 1000 --group 1000 -- sh -c 'cat >>/home/joshua/.ssh/authorized_keys'
else
	echo "    (no $ports_unit: skipped)"
fi

echo "==> restarting (provisioning upgrades the kernel; podman needs modules for the running one)"
incus restart "$name"
until incus exec "$name" -- systemctl is-active --quiet sshd >/dev/null 2>&1; do sleep 2; done

echo "==> pinning the VM's SSH host key on the host"
ssh-keygen -R "$ip" >/dev/null 2>&1 || true
ssh-keygen -R "$name" >/dev/null 2>&1 || true
hostkey="$(incus exec "$name" -- cat /etc/ssh/ssh_host_ed25519_key.pub | awk '{print $1, $2}')"
echo "$name,$ip $hostkey" >>~/.ssh/known_hosts

echo "==> repos fetch from the host's mirrors, and push through the host"
"$here/git-remotes.sh" "$name" --no-push

echo "==> commit-signing key"
"$here/signing-key.sh" "$name" || echo "    not finished: fix the above, then run $here/signing-key.sh $name"

echo "==> snapshot 'clean'"
incus snapshot create "$name" clean

echo "Done. Connect with: ssh $name (if it has a Host entry in ~/.ssh/config) or ssh joshua@$ip"
