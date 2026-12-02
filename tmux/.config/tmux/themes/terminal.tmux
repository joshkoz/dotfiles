# --> Terminal: uses only the terminal's own 16 palette colours (plus its default foreground and background),
# so tmux follows whatever palette the terminal has: Noctalia sets Ghostty's (`theme = noctalia`).
# Same layout as kanagawa.tmux. Pairings are chosen to stay readable on light palettes too: coloured text
# on the terminal background, and palette 0 ("black") on blue for the current window.

# status
set -g status "on"
set -g status-justify "left"
set -g status-left-length "100"
set -g status-right-length "150"
set -g status-style "fg=default bg=default"
set -gu status-bg # in case a previous theme set it (a reload doesn't clear options)
set -gu status-fg

# messages
set -g message-style "fg=blue,bg=default,bold,align=centre"
set -g message-command-style "fg=blue,bg=default,bold,align=centre"

# panes
set -g pane-border-style "fg=brightblack"
set -g pane-active-border-style "fg=blue"

# windows
setw -g window-status-activity-style "fg=default,bg=default,none"
setw -g window-status-separator ""
setw -g window-status-style "fg=default,bg=default,none"

# modes
setw -g clock-mode-colour "blue"
setw -g mode-style "fg=black,bg=blue,bold"

# Session name: yellow while the prefix is pressed, blue in copy mode
set -g status-left "#{?client_prefix,#[fg=yellow],#{?pane_in_mode,#[fg=blue],#[fg=default]}} #S #[fg=brightblack]| "
set -g status-right " #[fg=brightblack]#(whoami)@#H "

# Each ends with #[default] so agents.tmux's icons (appended after) sit on the bar's own background
setw -g window-status-format "#[fg=brightblack,italics] #I: #W #[default]"
setw -g window-status-current-format "#[fg=black,bg=blue] #I: #W #[default]"
