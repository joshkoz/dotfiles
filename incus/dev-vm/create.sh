#!/usr/bin/env bash
# Build the dev VM from scratch. Run on the HOST as joshua (needs the `incus` group; works in my
# restricted Incus project). Usage: incus/dev-vm/create.sh [name]   (default: dev)
#
# - Arch cloud image, 12 vCPU / 24 GiB / 200 GiB, fixed IP on incusbr0 (ssh alias `dev`)
# - dotfiles mounted read-only at /mnt/dotfiles; nothing else from the host
# - git/GitHub only through the host's 1Password agent, forwarded on `ssh dev` (ForwardAgent)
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
	-c cloud-init.user-data="$userdata" \
	-d root,size=200GiB
incus config device override "$name" eth0 ipv4.address="$ip"
incus config device add "$name" dotfiles disk source="$dotfiles" path=/mnt/dotfiles readonly=true >/dev/null
# Shared work data, read-write (one copy: host DataGrip exports, agents in the VM read/write).
# Needs the paths in the project's restricted.devices.disk.paths.
for d in scratch reports; do
	[[ -d $HOME/work/$d ]] &&
		incus config device add "$name" "work-$d" disk source="$HOME/work/$d" path="/home/joshua/work/$d" >/dev/null
done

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

echo "==> restarting (provisioning upgrades the kernel; podman needs modules for the running one)"
incus restart "$name"
until incus exec "$name" -- systemctl is-active --quiet sshd >/dev/null 2>&1; do sleep 2; done

echo "==> pinning the VM's SSH host key on the host"
ssh-keygen -R "$ip" >/dev/null 2>&1 || true
ssh-keygen -R "$name" >/dev/null 2>&1 || true
hostkey="$(incus exec "$name" -- cat /etc/ssh/ssh_host_ed25519_key.pub | awk '{print $1, $2}')"
echo "$name,$ip $hostkey" >>~/.ssh/known_hosts

echo "==> snapshot 'clean'"
incus snapshot create "$name" clean

echo "Done. Connect with: ssh $name (if it has a Host entry in ~/.ssh/config) or ssh -A joshua@$ip"
