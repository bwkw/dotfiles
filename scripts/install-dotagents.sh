#!/bin/bash
set -euo pipefail
cd "$HOME/private/dotagents"
# Keep in-progress skill edits local until their author chooses to install them.
changes=$(git status --porcelain)
if [[ -n "$changes" ]]; then
  echo 'Skipping dotagents install: local edits present in ~/private/dotagents.'
  exit 0
fi
./scripts/setup.sh install
