alias k=kubectl
alias vim=nvim

bindkey -s '^f' "^utmux-sessionizer^M"

open() { xdg-open "${1:A}" }

function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	if cwd="$(command cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
		builtin cd -- "$cwd"
	fi
	rm -f -- "$tmp"
}

alias -s md=bat
alias -s yaml="bat -l yaml"
alias -s yml="bat -l yaml"
alias -s json="jless"
alias -s conf="$EDITOR"

alias -g C='| wl-copy'

function pwgen(){
    head -c30 /dev/urandom | base64
}

alias agent-local='ln -sfn ~/.1password/agent.sock ~/.ssh/agent.sock'

# Dev VM (Incus), host only:
if [[ $HOST != dev ]]; then
	# A plain shell in the VM; tmux stays on the host. The login forwards my 1Password agent (git
	# push/sign). The dashboard, API and stack ports are forwarded all the time by dev-vm-ports.service.
	alias dev='ssh dev'

	# Root in the VM (there's no sudo inside it): updates, packages, system config.
	alias devroot='incus exec dev -- bash -l'

	# Host-side helpers that name work accounts live in the private work repo (e2e-vm, token push).
	[[ -d ~/work/scripts/dev-vm ]] && path+=(~/work/scripts/dev-vm)
fi
