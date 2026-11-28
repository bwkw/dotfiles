#!/bin/bash
set -euo pipefail
cd "$HOME"

# Read the effective config (including XDG and includes) before adding a default.
set_default() {
  if ! git config --get "$1" >/dev/null; then
    git config --global "$1" "$2"
  fi
}

set_default user.name bwkw
set_default user.email 63583536+bwkw@users.noreply.github.com
if command -v delta >/dev/null; then
  set_default core.pager delta
fi
