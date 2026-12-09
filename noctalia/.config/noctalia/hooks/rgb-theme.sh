#!/usr/bin/env bash
# PC lighting follows the Noctalia theme: the palette's primary colour on every OpenRGB device
# (fans + pump, board, GPU, RAM). Run by noctalia's `started` and `colors_changed` hooks.
# Primary comes from the btop theme Noctalia generates (theme[title] = colors.primary). Theme colours
# are pastel, which LEDs show as near-white, so keep the hue and use full saturation and brightness.
# A grey palette (no real hue) gives white. No OpenRGB server (other machines): does nothing.
set -euo pipefail
command -v openrgb >/dev/null || exit 0

sleep 1 # colors_changed can fire before the templates are rewritten
theme="${XDG_CONFIG_HOME:-$HOME/.config}/btop/themes/noctalia.theme"
hex="$(sed -n 's/^theme\[title\]="#\([0-9a-fA-F]\{6\}\)"$/\1/p' "$theme" 2>/dev/null | head -1)"
[[ -n $hex ]] || exit 0

colour="$(awk -v r=$((16#${hex:0:2})) -v g=$((16#${hex:2:2})) -v b=$((16#${hex:4:2})) 'BEGIN {
	max = r; if (g > max) max = g; if (b > max) max = b
	min = r; if (g < min) min = g; if (b < min) min = b
	d = max - min
	if (d < 20) { print "FFFFFF"; exit }              # grey: no hue worth showing
	if (max == r) h = 60 * (((g - b) / d) % 6)
	else if (max == g) h = 60 * ((b - r) / d + 2)
	else h = 60 * ((r - g) / d + 4)
	if (h < 0) h += 360
	m = (h / 60) % 2 - 1; x = 1 - (m < 0 ? -m : m); s = int(h / 60)
	R = (s == 0 || s == 5) ? 1 : (s == 1 || s == 4) ? x : 0
	G = (s == 1 || s == 2) ? 1 : (s == 0 || s == 3) ? x : 0
	B = (s == 3 || s == 4) ? 1 : (s == 2 || s == 5) ? x : 0
	printf "%02X%02X%02X", R * 255, G * 255, B * 255 }')"

openrgb --color "$colour" >/dev/null 2>&1 || true
