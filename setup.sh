#!/bin/bash
set -euo pipefail

if [[ $(uname -s) != Darwin ]]; then
  echo 'This setup requires macOS.' >&2
  exit 1
fi
cd "$(dirname "$0")"

# A new macOS shell might not have evaluated brew shellenv yet.
if ! command -v brew >/dev/null; then
  for prefix in /opt/homebrew /usr/local; do
    if [[ -x "$prefix/bin/brew" ]]; then
      eval "$("$prefix/bin/brew" shellenv)"
      break
    fi
  done
fi

for arg in "$@"; do
  if [[ "$arg" == --dry-run ]] && ! { command -v mise && command -v brew; } >/dev/null; then
    echo 'Preview requires Homebrew and mise. Run ./setup.sh to install them.' >&2
    exit 1
  fi
done

if ! command -v brew >/dev/null; then
  installer=$(mktemp)
  trap 'rm -f "$installer"' EXIT
  /usr/bin/curl --fail --show-error --silent --location \
    https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$installer"
  /bin/bash "$installer"
  case "$(uname -m)" in
    arm64) eval "$(/opt/homebrew/bin/brew shellenv)" ;;
    *)     eval "$(/usr/local/bin/brew shellenv)" ;;
  esac
fi
if ! command -v mise >/dev/null; then
  brew install mise
fi

mise trust ./mise.toml
mise bootstrap --skip-dirty "$@"
