#!/usr/bin/env bash
# Give the dev VM its own commit-signing key, so signing doesn't need the forwarded 1Password agent.
# Run on the HOST with the VM running (create.sh calls it); safe to re-run.
# Usage: incus/dev-vm/signing-key.sh [name]   (default: dev)
#
# - The private key is made in the VM and never leaves it. No passphrase: agents commit unattended.
# - The VM's git picks it up from ~/.config/git/machine.gitconfig (git/.gitconfig includes that
#   per-machine file), so the shared dotfiles keep the 1Password key for every other machine.
# - On GitHub it's added as a signing key only, never an authentication key: it can make commits
#   show as Verified, but it can't log in, clone or push.
# - Its public key goes into ssh/.ssh/allowed_signers here, so `git log --show-signature` checks it.
#   Commit that file afterwards.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
dotfiles="$(cd "$here/../.." && pwd)"
name="${1:-dev}"
key=/home/joshua/.ssh/git-signing
title="dev VM commit signing ($name)"
signers="$dotfiles/ssh/.ssh/allowed_signers"

vm() { incus exec "$name" --user 1000 --group 1000 --env HOME=/home/joshua --cwd /home/joshua -- "$@"; }

echo "==> key in the VM ($key)"
vm sh -c "[ -f $key ] || ssh-keygen -q -t ed25519 -N '' -C '$title' -f $key"
vm sh -c "mkdir -p ~/.config/git && cat > ~/.config/git/machine.gitconfig" <<EOF
# Written by dotfiles incus/dev-vm/signing-key.sh: this VM signs commits with its own key.
[user]
	signingkey = $key
EOF
pub="$(vm cat "$key.pub" | cut -d' ' -f1,2)"
echo "    $pub"

echo "==> allowed_signers"
if grep -qF "$pub" "$signers"; then
	echo "    already there"
else
	echo "josh@joshkoz.com,josh.koz@avarni.co $pub" >>"$signers"
	echo "    added; commit ssh/.ssh/allowed_signers"
fi

echo "==> GitHub signing key"
if ! keys="$(gh api user/ssh_signing_keys --jq '.[].key' 2>/dev/null)"; then
	cat >&2 <<EOF
    gh can't read your signing keys (it needs the admin:ssh_signing_key scope). Run:
      gh auth refresh -h github.com -s admin:ssh_signing_key
    then run this script again.
EOF
	exit 1
fi
if grep -qF "$pub" <<<"$keys"; then
	echo "    already on GitHub"
else
	tmp="$(mktemp)"
	echo "$pub $title" >"$tmp"
	gh ssh-key add "$tmp" --type signing --title "$title"
	rm -f "$tmp"
fi

echo "==> check: a signed commit in a throwaway repo"
vm sh -c 'd=$(mktemp -d) && cd $d && git init -q && SSH_AUTH_SOCK= git commit -q --allow-empty -m probe &&
	git log --show-signature -1 2>&1 | grep -E "Good|error|No signature"; rm -rf $d'
