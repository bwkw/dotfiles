#!/bin/bash
# Real mise and zsh, isolated from the user's config, tools and Homebrew.
set -euo pipefail
if [[ $# -gt 1 || ($# -eq 1 && ${1:-} != --with-tools) ]]; then
  echo "Usage: $0 [--with-tools]" >&2
  exit 2
fi
repo=$(cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT

# Start a new process so inherited mise/XDG overrides cannot reach the real home.
mkdir -p "$scratch/home" "$scratch/bin"
mkdir -p "$scratch/checkout"
(cd "$repo" && tar --exclude=.git -cf - .) | (cd "$scratch/checkout" && tar -xf -)
for tool in mise brew git fzf rg delta wt; do
  executable=$(command -v "$tool") || { echo "Missing $tool. Run setup.sh first." >&2; exit 1; }
  ln -s "$executable" "$scratch/bin/$tool"
done
env -i HOME="$scratch/home" PATH="$scratch/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
  TMPDIR="$scratch" TERM=xterm-256color MISE_OFFLINE=1 GIT_CONFIG_NOSYSTEM=1 /bin/bash -se -- "$scratch/checkout" "${1:-}" <<'CHECK'
set -uo pipefail
repo=$1
cd "$HOME"
mkdir -p "$HOME/.config/mise" "$HOME/.config/git"
printf '%s\n' '[env]' 'SHELL_TEST_VALUE = "keep-me"' > "$HOME/.config/mise/config.toml"
cp "$HOME/.config/mise/config.toml" "$HOME/before.toml"
printf '%s\n' 'alias preexisting=true' > "$HOME/.zshrc"
printf '%s\n' 'user-local-pattern' > "$HOME/.config/git/ignore"
[[ -x "$repo/setup.sh" ]] || { echo 'Missing setup.sh' >&2; exit 1; }
if ! preview=$("$repo/setup.sh" --dry-run --only dotfiles,mise-shell-activate,tools 2>&1); then
  echo "$preview" >&2
  exit 1
fi
for tool in node pnpm uv portless; do
  if ! grep -Eq "$tool@[^ ]+.*would install" <<< "$preview"; then
    echo "Missing $tool in first-run preview:" >&2
    echo "$preview" >&2
    exit 1
  fi
done
test ! -e "$HOME/.config/mise/conf.d/10-dotfiles.toml"
if [[ $2 == --with-tools ]]; then
  MISE_OFFLINE=0 "$repo/setup.sh" --only dotfiles,mise-shell-activate,tools
  zsh -lic '
    set -e
    for tool in node pnpm uv portless; do
      backend=$tool
      [[ $tool != portless ]] || backend=npm:portless
      expected=$(mise current "$backend")
      binary=$(command -v "$tool")
      [[ "$binary" == "$HOME/"* ]] || { echo "Unexpected path: $binary" >&2; exit 1; }
      version=$("$tool" --version)
      case "$tool" in
        node) version=${version#v} ;;
        uv) version=${version#uv }; version=${version%% *} ;;
      esac
      [[ "$version" == "$expected" ]] || { echo "$tool: expected $expected, got $version" >&2; exit 1; }
      echo "$tool $version"
    done
  '
else
  "$repo/setup.sh" --only dotfiles,mise-shell-activate
fi
cmp "$HOME/.config/mise/config.toml" "$HOME/before.toml"
grep -Fxq 'alias preexisting=true' "$HOME/.zshrc"
grep -Fxq 'user-local-pattern' "$HOME/.config/git/ignore"
grep -Fq 'brew shellenv' "$HOME/.zprofile"
zsh -ic 'alias gs' | grep -F 'git status -s'
cmp "$repo/config/tools.toml" "$HOME/.config/mise/conf.d/10-dotfiles.toml"
git init -q sample
git -C sample check-ignore -q .claude/settings.local.json
cd sample
printf 'ignored/\n' > .gitignore
mkdir -p src ignored
touch 'src/two words.ts' ignored/noise.ts
script -q /dev/null zsh -ic '
  bindkey "^R"; bindkey "^T"
  eval "$FZF_CTRL_T_COMMAND" > "$HOME/candidates"
' </dev/null > "$HOME/bindings"
grep -Fq 'fzf-history-widget' "$HOME/bindings"
grep -Fq 'fzf-file-widget' "$HOME/bindings"
grep -Fxq 'src/two words.ts' "$HOME/candidates"
if grep -Eq '^ignored/|^\.git/' "$HOME/candidates"; then exit 1; fi
FZF_CTRL_T_COMMAND='' script -q /dev/null zsh -ic 'bindkey "^T"' </dev/null > "$HOME/custom-binding"
if grep -Fq 'fzf-file-widget' "$HOME/custom-binding"; then exit 1; fi
cd "$HOME"
git config --file "$HOME/.config/git/config" user.email existing@example.test
bash "$repo/scripts/configure-git.sh"
test "$(git config --get user.email)" = existing@example.test
test "$(git var GIT_PAGER)" = delta
git -C sample add 'src/two words.ts'
printf 'const value = 2;\n' > 'sample/src/two words.ts'
GIT_TRACE2_EVENT="$HOME/git-trace" DELTA_PAGER=cat \
  script -q /dev/null git -C sample diff </dev/null > "$HOME/rendered-diff"
grep -Fq '"argv":["delta"]' "$HOME/git-trace"
grep -Fq 'value' "$HOME/rendered-diff"
git config --global core.pager 'less -S'
bash "$repo/scripts/configure-git.sh"
test "$(git var GIT_PAGER)" = 'less -S'
printf '%s\n' 'alias local_only=true' >> "$HOME/.zshrc"
printf '%s\n' 'notes.local' >> "$HOME/.config/git/ignore"
cp "$HOME/.zshrc" "$HOME/before.zshrc"
cp "$HOME/.config/git/ignore" "$HOME/before.ignore"
"$repo/setup.sh" --only dotfiles,mise-shell-activate
cmp "$HOME/.zshrc" "$HOME/before.zshrc"
cmp "$HOME/.config/git/ignore" "$HOME/before.ignore"
bash "$repo/tests/workstation.sh" "$repo" "$2"
CHECK
