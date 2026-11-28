#!/bin/bash
# Called by smoke.sh inside its disposable home.
set -euo pipefail
repo=$1
cd "$HOME/sample"
git -c user.name=Test -c user.email=test@example.test commit -qm 'fixture' --allow-empty
zsh -ic '
  set -e
  wt switch --create review-test
  [[ $(git branch --show-current) == review-test ]]
  wt list --format=json > "$HOME/worktrees.json"
'
grep -q 'review-test' "$HOME/worktrees.json"

# The CI runner has no agent accounts or OrbStack VM. Exercise just those boundaries.
mkdir -p "$HOME/fixture-bin" "$HOME/private/dotagents/scripts"
for tool in codex claude; do
  printf '#!/bin/sh\n[ "$1" = --version ] && echo "%s test"\n' "$tool" > "$HOME/fixture-bin/$tool"
done
printf '#!/bin/sh\n[ "$1 $2" = "create --help" ] && echo "  --isolated  Create an isolated machine"\n' > "$HOME/fixture-bin/orb"
chmod +x "$HOME/fixture-bin/"*
printf '\nexport PATH="$HOME/fixture-bin:$TMPDIR/bin:$PATH"\n' >> "$HOME/.zprofile"
cat > "$HOME/private/dotagents/scripts/setup.sh" <<'DOTAGENTS'
#!/bin/sh
case "$1" in status|doctor) ;; *) exit 2 ;; esac
echo "dotagents $1 called"
test ! -e "$HOME/$1-fault"
DOTAGENTS
chmod +x "$HOME/private/dotagents/scripts/setup.sh"
cd "$repo"
if [[ $2 == --with-tools ]]; then
  mise run doctor > "$HOME/doctor.log"
  grep -Fq 'dotagents status called' "$HOME/doctor.log"
  touch "$HOME/status-fault"
  if mise run doctor > "$HOME/doctor.log" 2>&1; then
    echo 'doctor missed a failed dotagents status check' >&2
    exit 1
  fi
  grep -Fq 'dotagents doctor called' "$HOME/doctor.log"
  rm "$HOME/status-fault"
fi
printf '#!/bin/sh\nexit 1\n' > "$HOME/fixture-bin/codex"
if mise run doctor > "$HOME/doctor.log" 2>&1; then
  echo 'doctor missed a broken CLI' >&2
  exit 1
fi
grep -Fq 'codex' "$HOME/doctor.log"
grep -Fq 'dotagents doctor called' "$HOME/doctor.log"
