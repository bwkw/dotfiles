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
[ "$1" = doctor ] || exit 2
echo "dotagents doctor called"
test ! -e "$HOME/doctor-fault"
DOTAGENTS
chmod +x "$HOME/private/dotagents/scripts/setup.sh"
cd "$repo"
if [[ $2 == --with-tools ]]; then
  mise run doctor > "$HOME/doctor.log"
  grep -Fq 'dotagents doctor called' "$HOME/doctor.log"
fi
touch "$HOME/doctor-fault"
printf '#!/bin/sh\nexit 1\n' > "$HOME/fixture-bin/codex"
if mise run doctor > "$HOME/doctor.log" 2>&1; then
  echo 'doctor missed a broken CLI and failing dotagents check' >&2
  exit 1
fi
grep -Fq 'codex' "$HOME/doctor.log"
grep -Fq 'dotagents doctor called' "$HOME/doctor.log"
