#!/bin/bash
# Real mise and zsh, isolated from the user's config, tools and Homebrew.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

# Start a new process so inherited mise/XDG overrides cannot reach the real home.
mkdir -p "$scratch/home" "$scratch/bin"
mkdir -p "$scratch/checkout"
(cd "$repo" && tar --exclude=.git -cf - .) | (cd "$scratch/checkout" && tar -xf -)
ln -s "$(command -v mise)" "$scratch/bin/mise"
ln -s "$(command -v brew)" "$scratch/bin/brew"
env -i HOME="$scratch/home" PATH="$scratch/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  TMPDIR="$scratch" MISE_OFFLINE=1 /bin/bash -se -- "$scratch/checkout" <<'CHECK'
repo=$1
cd "$HOME"
mkdir -p "$HOME/.config/mise" "$HOME/.config/git"
printf '%s\n' '[env]' 'SHELL_TEST_VALUE = "keep-me"' > "$HOME/.config/mise/config.toml"
cp "$HOME/.config/mise/config.toml" "$HOME/before.toml"
printf '%s\n' 'alias preexisting=true' > "$HOME/.zshrc"
printf '%s\n' 'user-local-pattern' > "$HOME/.config/git/ignore"
[[ -x "$repo/setup.sh" ]] || { echo 'Missing setup.sh' >&2; exit 1; }
"$repo/setup.sh" --only dotfiles,mise-shell-activate
cmp "$HOME/.config/mise/config.toml" "$HOME/before.toml"
grep -Fxq 'alias preexisting=true' "$HOME/.zshrc"
grep -Fxq 'user-local-pattern' "$HOME/.config/git/ignore"
grep -Fq 'brew shellenv' "$HOME/.zprofile"
zsh -ic 'alias gs' | grep -F 'git status -s'
mise current | grep -E 'node[[:space:]]+24\.22\.1'
git init -q sample
git -C sample check-ignore -q .claude/settings.local.json
printf '%s\n' 'alias local_only=true' >> "$HOME/.zshrc"
printf '%s\n' 'notes.local' >> "$HOME/.config/git/ignore"
cp "$HOME/.zshrc" "$HOME/before.zshrc"
cp "$HOME/.config/git/ignore" "$HOME/before.ignore"
"$repo/setup.sh" --only dotfiles,mise-shell-activate
cmp "$HOME/.zshrc" "$HOME/before.zshrc"
cmp "$HOME/.config/git/ignore" "$HOME/before.ignore"
CHECK
