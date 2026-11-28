# Runs in a fresh interactive login zsh, from the user's home.
typeset -i failures=0
for tool in node pnpm uv portless wt codex claude; do
  if version=$("$tool" --version 2>/dev/null); then
    printf '✓ %s  %s\n' "$tool" "$version"
  else
    printf '✗ %s が起動しません。./setup.sh の導入結果と PATH を確認してください。\n' "$tool" >&2
    (( ++failures ))
  fi
done

if (( $+commands[wt] && ! $+functions[wt] )); then
  print -u2 '✗ wt の zsh 連携が無効です。./setup.sh でシェル設定を反映してください。'
  (( ++failures ))
fi
if [[ "$(orb create --help 2>/dev/null)" == *--isolated* ]]; then
  print '✓ OrbStack で隔離環境を作成できます。'
else
  print -u2 '✗ orb create --isolated が見つかりません。OrbStack の導入とバージョンを確認してください。'
  (( ++failures ))
fi

dotagents="$HOME/private/dotagents/scripts/setup.sh"
if [[ ! -x "$dotagents" ]]; then
  print -u2 '✗ dotagents が見つかりません。./setup.sh で取得してください。'
  (( ++failures ))
else
  for check in status doctor; do
    if ! "$dotagents" "$check"; then
      print -u2 "✗ dotagents の $check で問題が見つかりました。"
      (( ++failures ))
    fi
  done
fi
exit $(( failures > 0 ))
