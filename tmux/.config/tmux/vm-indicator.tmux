# Marks a tmux running inside a VM (the dev VM); the host is left as the theme draws it.
# Works with any theme because it adds to what the theme set instead of replacing it, so source it
# AFTER the theme:
# - a DEV badge in front of the theme's own status-left (always visible)
# - a background tint for the bar (status-bg, which themes also use; shows wherever the theme doesn't paint
#   a segment's own background: the whole bar on Kanagawa, the gaps on Catppuccin/Nightfly)
if-shell "systemd-detect-virt --vm --quiet" {
  set -g status-bg "#2d4f67"
  # Prepend once: a reload re-sources the theme, which resets status-left, but don't stack badges on a
  # theme that doesn't set it
  if-shell -F "#{m:* DEV *,#{status-left}}" "" {
    set -gF status-left "#[fg=#16161d,bg=#ffa066,bold] DEV #[default]#{status-left}"
  }
}
