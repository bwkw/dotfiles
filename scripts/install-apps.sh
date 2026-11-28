#!/bin/bash
set -euo pipefail

# Keep existing installations, including apps installed outside Homebrew.
install_app() {
  local cask=$1 bundle=$2
  if [[ -d "/Applications/$bundle.app" || -d "$HOME/Applications/$bundle.app" ]]; then
    return 0
  fi
  brew install --cask "$cask"
}

install_app visual-studio-code "Visual Studio Code"
install_app cursor "Cursor"
install_app warp "Warp"
install_app orbstack "OrbStack"
install_app dbeaver-community "DBeaver"
install_app google-chrome "Google Chrome"
install_app raycast "Raycast"
install_app chatgpt "ChatGPT"
install_app claude "Claude"
