alias gs='git status -s'
alias gi='git init'
alias ga='git add'
alias gci='git commit -m'
alias gcl='git clone'
alias gp='git push origin HEAD'
alias gpull='git pull'
alias gco='git checkout'
alias gbr='git branch'
alias gl='git log --oneline'
alias gr='git rm'
alias greset='git reset --hard HEAD'
alias gd='git diff'
alias gstash='git stash'
alias ni='npm install'
alias c='clear'
alias s='source'
alias cu='cursor'

typeset -U path
path+=("$HOME/go/bin" "/Applications/Visual Studio Code.app/Contents/Resources/app/bin")
if [[ -n ${HOMEBREW_PREFIX:-} ]]; then
  path=("$HOMEBREW_PREFIX/opt/curl/bin" $path)
  path+=("$HOMEBREW_PREFIX/opt/libpq/bin")
  if (( ! $+functions[_z] )) && [[ -r "$HOMEBREW_PREFIX/etc/profile.d/z.sh" ]]; then
    source "$HOMEBREW_PREFIX/etc/profile.d/z.sh"
  fi
fi

if [[ -o interactive ]] && (( $+commands[wt] && ! $+functions[wt] )); then
  eval "$(command wt config shell init zsh)"
fi

if [[ -o interactive && -t 0 ]] && (( $+commands[fzf] && ! $+functions[fzf-history-widget] )); then
  if (( $+commands[rg] && ! ${+FZF_CTRL_T_COMMAND} )); then
    export FZF_CTRL_T_COMMAND="rg --files --hidden --glob '!.git'"
  fi
  source <(fzf --zsh)
fi
