#!/usr/bin/env bash

# Check if stow is installed
if ! command -v stow &> /dev/null; then
    echo "Stow not found. Please install stow."
    exit 1
fi

# Directories that live in the repo but aren't stow packages (not mirrored into $HOME)
skip=(kbd scripts incus)

# Loop through directories
for dir in */ ; do
    if [[ " ${skip[*]} " == *" ${dir%/} "* ]]; then
        echo "Skipping $dir"
        continue
    fi
    echo "Stowing $dir"
    stow -v -R -t ~ "${dir}"
done

echo "All done."

