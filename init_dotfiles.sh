#!/usr/bin/env bash
# Stow every package in this repo into $HOME, except the ones skipped for this OS.
# Pass -n (or --dry-run) to see what stow would do without changing anything.

# Check if stow is installed
if ! command -v stow &> /dev/null; then
    echo "Stow not found. Please install stow."
    exit 1
fi

stow_flags=(-v -R -t ~)
if [[ $1 == -n || $1 == --dry-run ]]; then
    stow_flags+=(-n)
    echo "Dry run: nothing will change"
fi

# Directories that live in the repo but aren't stow packages (not mirrored into $HOME)
skip=(kbd scripts incus)

# Packages for the other OS. A package named <name>-linux or <name>-macos holds the per-OS
# part of <name> (e.g. ghostty-macos provides ~/.config/ghostty/os.conf, which ghostty's config includes).
# Patterns are quoted so they match package names below instead of expanding here.
case "$(uname -s)" in
    Darwin)
        skip+=('*-linux' claude fontconfig hyprland noctalia systemd testcontainers x11 xdg)
        ;;
    Linux)
        skip+=('*-macos' aerospace alacritty)
        ;;
esac

cd "$(dirname "$0")" || exit 1

# Loop through directories
for dir in */ ; do
    pkg=${dir%/}
    skipped=false
    for pattern in "${skip[@]}"; do
        # shellcheck disable=SC2053 # unquoted on purpose, so *-linux matches as a pattern
        if [[ $pkg == $pattern ]]; then
            skipped=true
            break
        fi
    done
    if $skipped; then
        echo "Skipping $dir"
        continue
    fi
    echo "Stowing $dir"
    stow "${stow_flags[@]}" "$pkg"
done

echo "All done."
