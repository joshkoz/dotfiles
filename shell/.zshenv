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
if [[ $OSTYPE == linux* ]]; then
	() {
		local link=$HOME/.ssh/agent.sock sock
		if [[ -n $SSH_TTY && -S $SSH_AUTH_SOCK && $SSH_AUTH_SOCK != $link ]]; then
			ln -sfn "$SSH_AUTH_SOCK" "$link"
		elif [[ ! -S $link ]]; then
			# ssh-add exits 2 when nothing is listening on the socket.
			for sock in $HOME/.ssh/agent/s.*(N=om); do
				SSH_AUTH_SOCK=$sock ssh-add -l &>/dev/null
				if (( $? != 2 )); then
					ln -sfn "$sock" "$link"
					return
				fi
			done
			ln -sfn "$HOME/.1password/agent.sock" "$link"
		fi
	}
	export SSH_AUTH_SOCK=$HOME/.ssh/agent.sock
fi
