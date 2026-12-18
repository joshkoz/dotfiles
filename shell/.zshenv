[[ -r "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"
export PATH="$PATH:$HOME/.local/bin:$HOME/.bin:$HOME/.dotnet/tools"
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_NOLOGO=1
export XDG_CONFIG_HOME=$HOME/.config
export EDITOR=nvim
export VISUAL=nvim
if [[ $OSTYPE == linux* ]]; then
	export TERMINAL=ghostty
	export DOCKER_HOST=unix:///run/user/$(id -u)/podman/podman.sock
fi
# Testcontainers settings live in ~/.testcontainers.properties (testcontainers/ package) so IDEs
# launched outside a shell pick them up too. Don't set TESTCONTAINERS_* here: env vars override that file.
export CLOUDSDK_PYTHON_SITEPACKAGES=1


# git and ssh use whichever agent ~/.ssh/agent.sock points at. An SSH login with a terminal and a
# forwarded agent takes the link over, so the connecting machine's 1Password signs and pushes.
# One-off commands (ssh host cmd, scp, rsync) get no terminal, so they leave the link alone and
# can't strand it when they disconnect. Once the agent behind the link is gone, the link moves to
# the newest forwarded agent that still answers, then to the local 1Password agent.
# ssh-add exits 2 when nothing is listening on the socket. A forwarded agent's socket file outlives
# its sshd when the machine restarts, so a forwarded link is checked for an answer, not just for a
# socket file, and dead ones are removed on the way.
if [[ $OSTYPE == linux* ]]; then
	() {
		local link=$HOME/.ssh/agent.sock sock dead=0
		if [[ ! -S $link ]]; then
			dead=1
		elif [[ ${link:A} == $HOME/.ssh/agent/* ]]; then
			SSH_AUTH_SOCK=$link ssh-add -l &>/dev/null
			(( $? == 2 )) && dead=1
		fi
		if [[ -n $SSH_TTY && -S $SSH_AUTH_SOCK && $SSH_AUTH_SOCK != $link ]]; then
			ln -sfn "$SSH_AUTH_SOCK" "$link"
		elif (( dead )); then
			for sock in $HOME/.ssh/agent/s.*(N=om); do
				SSH_AUTH_SOCK=$sock ssh-add -l &>/dev/null
				if (( $? != 2 )); then
					ln -sfn "$sock" "$link"
					return
				fi
				rm -f "$sock"
			done
			ln -sfn "$HOME/.1password/agent.sock" "$link"
		fi
	}
	export SSH_AUTH_SOCK=$HOME/.ssh/agent.sock
fi
