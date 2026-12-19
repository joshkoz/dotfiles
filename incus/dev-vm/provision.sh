#!/usr/bin/env bash
# Provision the dev VM. Runs INSIDE the VM as root (create.sh calls it); safe to re-run.
# Toolchain from the official repos, dotfiles linked from the read-only host mount,
# rootless podman for compose/Testcontainers. No gcloud, no 1Password, no host home.
set -euo pipefail

user=joshua
home=/home/$user
dotfiles_mount=/mnt/dotfiles

run_as_user() { (cd "$home" && sudo -u "$user" -H bash -lc "cd ~ && $1"); }   # not from /root: dotnet tools fail there

echo "==> packages"
pacman-key --init >/dev/null 2>&1 || true
# .NET stays on 10 (the work repos target net10.0, global.json pins SDK 10.0.x). Arch's unversioned
# dotnet-* packages moved to 11 on 2026-12, so use the -10.0 ones. One-time swap: drop the unversioned
# packages first (-dd: marksman needs dotnet-runtime-10.0, which the -10.0 packages below bring back).
dotnet_unversioned=(dotnet-sdk aspnet-runtime aspnet-targeting-pack dotnet-runtime dotnet-targeting-pack)
if pacman -Q "${dotnet_unversioned[@]}" 2>/dev/null | grep -q .; then
	pacman -Rdd --noconfirm $(pacman -Qq "${dotnet_unversioned[@]}" 2>/dev/null)
fi
pacman -Syu --noconfirm --needed \
	base-devel git openssh sudo zsh zsh-syntax-highlighting zsh-autosuggestions stow \
	neovim tmux ripgrep fd fzf zoxide starship git-delta jq unzip wget less man-db \
	python uv rustup dotnet-sdk-10.0 aspnet-runtime-10.0 aspnet-targeting-pack-10.0 nodejs pnpm \
	podman passt fuse-overlayfs docker-compose podman-compose \
	github-cli opencode terraform \
	ghostty-terminfo \
	lua-language-server marksman clang tree-sitter-cli tflint \
	socat bubblewrap \
	nss atk at-spi2-core libcups libdrm libxkbcommon libxcomposite libxdamage libxrandr libxfixes \
	mesa pango cairo alsa-lib libxshmfence gtk3   # Playwright's Chromium (Arch isn't a supported distro: no --with-deps)

echo "==> Rex (Superlogical's pacman repo; updates come with pacman -Syu)"
# What their install.sh does for Arch, with the signing key pinned instead of trusting whatever
# rex.asc the URL serves. The repo has no keyring package (only `rex`), so on a key rotation installs fail
# with a signature error: check the new key's fingerprint against Superlogical's docs and update it here.
# https://www.superlogical.com/rex/docs/linux/installation
rex_key_fpr=E28636AC71905C6DDE40C1EDFAA6B80F641307A7   # Superlogical Package Signing
if ! pacman-key --list-keys "$rex_key_fpr" >/dev/null 2>&1; then
	tmp=$(mktemp -d)
	curl -fsSL -o "$tmp/rex.asc" https://pkgs.superlogical.com/rex/keys/rex.asc
	pacman-key --add "$tmp/rex.asc"
	rm -rf "$tmp"
fi
pacman-key --lsign-key "$rex_key_fpr" >/dev/null   # fails if the downloaded file didn't hold this key
printf '%s\n' '[rex]' 'SigLevel = Required DatabaseRequired' \
	'Server = https://pkgs.superlogical.com/rex/arch/stable/$arch' >/etc/pacman.d/rex.conf
grep -qxF 'Include = /etc/pacman.d/rex.conf' /etc/pacman.conf || echo 'Include = /etc/pacman.d/rex.conf' >>/etc/pacman.conf
pacman -Syu --noconfirm --needed rex   # also ships /etc/ssh/ssh_config.d/50-rex.conf (TERM fallback)

echo "==> locale en_AU.UTF-8 (same as the host). /etc/environment too: 'ssh dev -t tmux ...' isn't a"
echo "    login shell, so locale.conf alone leaves LANG empty and tmux turns emoji/icons into '_'"
grep -q '^en_AU.UTF-8 UTF-8' /etc/locale.gen || echo 'en_AU.UTF-8 UTF-8' >>/etc/locale.gen   # the cloud image's list doesn't include it
locale-gen >/dev/null
echo 'LANG=en_AU.UTF-8' >/etc/locale.conf
grep -q '^LANG=' /etc/environment 2>/dev/null || echo 'LANG=en_AU.UTF-8' >>/etc/environment

echo "==> Microphone from the host, for Claude Code's /voice: ALSA's default device goes to the host's"
echo "    PipeWire over the bridge. Only works while \`systemctl --user start dev-mic\` runs on the host"
echo "    (nixos-config modules/dev-mic.nix); otherwise the connection is refused and there's no mic."
pacman -S --noconfirm --needed alsa-utils alsa-plugins libpulse   # arecord, ALSA's pulse plugin, libpulse
install -d -m 755 /etc/pulse/client.conf.d
printf '%s\n' 'default-server = tcp:10.77.0.1:4713' 'autospawn = no' >/etc/pulse/client.conf.d/50-host.conf
printf '%s\n' 'pcm.!default { type pulse }' 'ctl.!default { type pulse }' >/etc/asound.conf

echo "==> sshd (the cloud image has no openssh, so it's started here, not by cloud-init)"
systemctl enable --now sshd
# Only local (-L) forwards, for every key: nothing gets a listener in the VM tunnelled back to the host.
printf '%s\n' '# Only local (-L) forwards: nothing gets a listener in the VM tunnelled back to the host.' \
	'AllowTcpForwarding local' 'AllowStreamLocalForwarding no' >/etc/ssh/sshd_config.d/10-forwarding.conf
sshd -t && systemctl reload sshd

echo "==> podman: short image names (rabbitmq:4-management) resolve to Docker Hub only"
printf '%s\n' '# Short image names (rabbitmq:4-management) mean Docker Hub, and only Docker Hub.' \
	'unqualified-search-registries = ["docker.io"]' >/etc/containers/registries.conf.d/10-docker-hub.conf

echo "==> user"
# create.sh's ~/work/scratch + ~/work/reports mounts make Incus create /home/joshua and ~/work before
# cloud-init adds the user, so both start out owned by root. Hand them over (not recursively: the
# mounts are the host's folders). Cloning into the non-empty ~/work: git init, add the remote,
# fetch, then `git checkout -f -t origin/main`.
chown "$user:$user" "$home" "$home/work" 2>/dev/null || true
install -d -m 700 -o "$user" -g "$user" "$home/.ssh"
chsh -s /usr/bin/zsh "$user" >/dev/null
grep -q "^$user:" /etc/subuid || usermod --add-subuids 100000-165535 --add-subgids 100000-165535 "$user"
loginctl enable-linger "$user"

echo "==> dotfiles (read-only mount, linked file by file so apps can still write their own dirs)"
run_as_user "
	set -euo pipefail
	mkdir -p ~/projects ~/.config ~/.local/bin ~/.local/share ~/.ssh ~/.claude ~/.config/systemd/user/sockets.target.wants
	chmod 700 ~/.ssh
	ln -sfn $dotfiles_mount ~/projects/dotfiles
	# skeleton files would make stow refuse to link the dotfiles' versions
	for f in ~/.bashrc ~/.bash_profile ~/.bash_logout ~/.zshrc ~/.zshenv; do [[ -L \$f ]] || rm -f \$f; done
	cd ~/projects/dotfiles
	stow --no-folding -R -t ~ shell git ssh ssh-linux neovim tmux opencode claude testcontainers
	# rootless podman API socket (docker-compose and Testcontainers use DOCKER_HOST)
	ln -sfn /usr/lib/systemd/user/podman.socket ~/.config/systemd/user/sockets.target.wants/podman.socket
"
echo "==> Google ADC via a local metadata stand-in (the host pushes a short-lived token in)"
grep -q '^GCE_METADATA_HOST=' /etc/environment || echo 'GCE_METADATA_HOST=127.0.0.1:8099' >>/etc/environment
run_as_user "
	mkdir -p ~/.config/systemd/user/default.target.wants
	cat > ~/.config/systemd/user/gce-metadata-shim.service <<'UNIT'
[Unit]
Description=Google metadata server stand-in for ADC (serves the host-pushed service-account token)
ConditionPathExists=$dotfiles_mount/incus/dev-vm/gce-metadata-shim.py

[Service]
ExecStart=/usr/bin/python3 -I $dotfiles_mount/incus/dev-vm/gce-metadata-shim.py
Restart=on-failure

[Install]
WantedBy=default.target
UNIT
	ln -sfn ../gce-metadata-shim.service ~/.config/systemd/user/default.target.wants/gce-metadata-shim.service
"
systemctl restart "user@$(id -u "$user").service" || true

echo "==> Rex personal server (systemd user service; linger keeps it, and its sessions, running between ssh logins)"
# The host connects with `rex -S ssh://dev`. sudo gives no user-bus environment, so point at it.
run_as_user "XDG_RUNTIME_DIR=/run/user/\$(id -u) rex server install"

echo "==> Claude Code (native installer, same as the host)"
if ! run_as_user 'command -v claude >/dev/null || [[ -x ~/.local/bin/claude ]]'; then
	run_as_user 'curl -fsSL https://claude.ai/install.sh | bash'
fi

echo "==> Atlassian CLI (acli, Atlassian's static binary; not in pacman)"
if [[ ! -x /usr/local/bin/acli ]]; then
	tmp=$(mktemp -d)
	curl -fsSL -o "$tmp/acli" "https://acli.atlassian.com/linux/latest/acli_linux_amd64/acli"
	install -o root -g root -m 0755 "$tmp/acli" /usr/local/bin/acli
	rm -rf "$tmp"
fi

echo "==> Rust stable toolchain (rustup from pacman; toolchains live in ~/.rustup, per user)"
run_as_user 'rustup toolchain list | grep -q stable || rustup default stable; rustup component add rust-analyzer; ln -sfn /usr/bin/rustup ~/.local/bin/rust-analyzer'
# rust-analyzer for rustaceanvim (Neovim). Arch's rustup ships no proxy for it in /usr/bin; rustup
# acts as one when called by that name.

echo "==> Roslyn language server for Neovim (dotnet global tool, same script as the host)"
run_as_user '[[ -x ~/.dotnet/tools/roslyn-language-server ]] || ~/.bin/update-roslyn-lsp.sh'

echo "==> Claude Code policy for the VM (root-owned, so nothing in the VM can loosen it): Bash sandbox"
install -d -m 755 /etc/claude-code
install -m 644 -o root -g root "$dotfiles_mount/incus/dev-vm/claude-managed-settings.json" /etc/claude-code/managed-settings.json

echo "==> done"
run_as_user 'echo "user: $(id -un) shell: $SHELL"; dotnet --list-sdks; node --version; pnpm --version; podman --version'
