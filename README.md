This is my dotfiles repo. There are many like it, but this one is mine.

# Prerequisites

Ensure [GNU Stow](https://www.gnu.org/software/stow/) is installed.

# Setup

1. Clone this Repository

2. Cd to the root of the repository and run the ./init_dotfiles.sh script. This will symlink paths into $HOME

3. Use [1password](https://developer.1password.com/docs/cli/secrets-environment-variables/) to load secrets into the environment

# How it works

The init script looks through all the directories in the root of this repo and runs stow on them with the target as $HOME,
except for the non-package directories listed in its `skip` array (`kbd/` keyboard layouts, `scripts/` run in place by systemd units).
It also skips the packages for the other OS: on macOS the Linux desktop packages and every `*-linux` package, on Linux
`aerospace/` and every `*-macos` package. A `<name>-linux` or `<name>-macos` package holds the per-OS part of `<name>`,
such as `ghostty-macos/`, which provides the `os.conf` that `ghostty/`'s config includes. Run `./init_dotfiles.sh -n`
for a dry run.
Stow will then symlink these files into the correct location. The paths within each directory are a mirror to the paths within $HOME.
