# Marks sessions that live in a VM with a DEV badge; host sessions are left as the theme draws them. Two cases:
# - on the host, a session tmux-sessionizer opened into the dev VM (it sets the session option @vm)
# - a tmux running inside the VM itself
# Works with any theme and any Noctalia palette:
# - the badge goes in front of whatever status-left the theme set, so source this AFTER the theme
# - it's monochrome (reverse video: the terminal's own foreground and background swapped), so it follows
#   the palette Noctalia gives Ghostty and always contrasts, light or dark
# Prepend once: a reload re-sources the theme, which resets status-left, but don't stack badges on a theme
# that doesn't set it.
if-shell "systemd-detect-virt --vm --quiet" {
  if-shell -F "#{m:* DEV *,#{status-left}}" "" {
    set -gF status-left "#[reverse,bold] DEV #[default] #{status-left}"
  }
} {
  # -F expands the theme's status-left now; doubled ## keep the @vm test for each session to evaluate
  # (#[ styles pass through -F as they are).
  if-shell -F "#{m:*@vm*,#{status-left}}" "" {
    set -gF status-left "##{?@vm,#[reverse##,bold] DEV #[default] ,}#{status-left}"
  }
}
