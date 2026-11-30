alias k=kubectl
alias vim=nvim
alias open='xdg-open'

bindkey -s '^f' "^utmux-sessionizer^M"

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
	# Attach to (or start) the `main` tmux session in the VM. The SSH login forwards my 1Password agent
	# (git push/sign from any pane) and forwards the dashboard (3000) and API (5118) to this machine's
	# localhost, so the browser and Auth0 callbacks work while a `dev` session is open.
	alias dev='ssh dev -o ExitOnForwardFailure=no -L 3000:localhost:3000 -L 5118:localhost:5118 -t tmux new-session -A -s main'

	# Root in the VM (there's no sudo inside it): updates, packages, system config.
	alias devroot='incus exec dev -- bash -l'

	# Host-side helpers that name work accounts live in the private work repo (e2e-vm, token push).
	[[ -d ~/work/scripts/dev-vm ]] && path+=(~/work/scripts/dev-vm)
fi
