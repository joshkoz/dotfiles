eval "$(starship init zsh)"
eval "$(zoxide init zsh)"

set -o emacs

# History lives in a directory (~/.local/state/zsh), not a bare file in $HOME: on NixOS that directory is
# kept across home wipes, and zsh saves by writing a copy and renaming it, which a single bind-mounted file breaks.
export HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
[[ -d ${HISTFILE:h} ]] || mkdir -p -m 700 "${HISTFILE:h}"
# One-time move from the old location (keeps a link so shells started before the move keep appending)
if [[ -f ~/.histfile && ! -L ~/.histfile && ! -e $HISTFILE ]]; then
	mv ~/.histfile "$HISTFILE" && ln -s "$HISTFILE" ~/.histfile
fi
export HISTSIZE=100000
export SAVEHIST=100000
export KEYTIMEOUT=1

unsetopt beep
setopt share_history 
setopt APPEND_HISTORY
# Immediately append history to the history file, not just when a shell exits
setopt INC_APPEND_HISTORY

# Keep secrets out of ~/.histfile
# - Start a command with a space to keep it out of history entirely
setopt HIST_IGNORE_SPACE
# - Commands that look like they carry a secret stay usable in this shell (up-arrow)
#   but are never written to the file (return 2). References like $TOKEN or op:// are fine.
_history_skip_secrets() {
  setopt localoptions nocasematch
  local secret_var='[a-z0-9_]*(password|passwd|secret|token|api_?key|access_?key|private_?key|client_?secret|rediscli_auth)[a-z0-9_]*=[^[:space:]$]'
  local known='(gh[pousr]_[a-z0-9]{36}|github_pat_|sk-ant-|sk-proj-|akia[0-9a-z]{16}|atatt|xox[abprs]-|ya29\.)'
  if [[ $1 =~ $secret_var || $1 =~ $known \
     || $1 =~ 'authorization:[[:space:]]*(bearer|basic|token)' \
     || $1 =~ '--password[= ][^[:space:]$]' \
     || $1 =~ '://[^/[:space:]:@]+:[^/[:space:]@$]+@' ]]; then
    return 2
  fi
  return 0
}
autoload -Uz add-zsh-hook
add-zsh-hook zshaddhistory _history_skip_secrets

# bindkey -v  # Vim mode
bindkey '^R' history-incremental-search-backward
bindkey ' ' magic-space

autoload -z edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line

zstyle :compinstall filename '/home/joshua/.zshrc'

autoload -Uz compinit
compinit


source $HOME/.config/zsh/aliases.zsh

# zsh-syntax-highlighting and zsh-autosuggestions: Arch packages install here; on NixOS /etc/zshrc loads them.
for plugin in zsh-syntax-highlighting zsh-autosuggestions; do
	[[ -r /usr/share/zsh/plugins/$plugin/$plugin.zsh ]] && source /usr/share/zsh/plugins/$plugin/$plugin.zsh
done
unset plugin

source <(fzf --zsh)

[[ -x /usr/share/dotnet/dotnet ]] && eval "$(cd $(mktemp -d) && /usr/share/dotnet/dotnet completions script zsh)"

backward-kill-dir () {
    local WORDCHARS=${WORDCHARS/\/}
    local WORDCHARS=${WORDCHARS/./}
    zle backward-kill-word
    zle -f kill
}
zle -N backward-kill-dir
bindkey '^[^?' backward-kill-dir


# pnpm
export PNPM_HOME="/home/joshua/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end
