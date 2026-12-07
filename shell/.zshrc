source ~/.config/zsh/init.zsh

# pnpm: set up in init.zsh (per-OS PNPM_HOME)

# Google Cloud CLI (host only; the dev VM has no gcloud)
[[ -r "$HOME/google-cloud-sdk/path.zsh.inc" ]] && source "$HOME/google-cloud-sdk/path.zsh.inc"
[[ -r "$HOME/google-cloud-sdk/completion.zsh.inc" ]] && source "$HOME/google-cloud-sdk/completion.zsh.inc"

# opencode
[[ -d "$HOME/.opencode/bin" ]] && export PATH="$HOME/.opencode/bin:$PATH"

# macOS: open the dev VM's main tmux session (Linux reaches the VM through tmux-sessionizer)
if [[ $OSTYPE == darwin* ]]; then
	alias dev="ssh dev -t tmux new -A -s main"
fi
