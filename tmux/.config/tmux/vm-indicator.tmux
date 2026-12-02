# Marks a tmux running inside a VM (the dev VM) with a DEV badge; the host is left as the theme draws it.
# Works with any theme and any Noctalia palette:
# - the badge goes in front of whatever status-left the theme set, so source this AFTER the theme
# - it's monochrome (reverse video: the terminal's own foreground and background swapped), so it follows
#   the palette Noctalia gives Ghostty and always contrasts, light or dark
if-shell "systemd-detect-virt --vm --quiet" {
  # Prepend once: a reload re-sources the theme, which resets status-left, but don't stack badges on a
  # theme that doesn't set it
  if-shell -F "#{m:* DEV *,#{status-left}}" "" {
    set -gF status-left "#[reverse,bold] DEV #[default] #{status-left}"
  }
}
