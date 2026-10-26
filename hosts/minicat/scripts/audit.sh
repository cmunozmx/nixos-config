#!/usr/bin/env bash
# Fail if any tracked/staged file looks like it contains a secret or private data.
set -uo pipefail
cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
files=$(git ls-files -co --exclude-standard)
bad=0
pat='BEGIN [A-Z ]*PRIVATE KEY|ghp_[A-Za-z0-9]{20}|AKIA[0-9A-Z]{16}|sk-[A-Za-z0-9]{20}|(api[_-]?key|token|secret|password)[A-Za-z_]*[ ]*[=:][ ]*["'"'"']?[A-Za-z0-9/+_-]{12,}'
for f in $files; do
  if grep -EIil "$pat" "$f" >/dev/null 2>&1; then echo "SUSPECT: $f"; bad=1; fi
done
echo "$files" | grep -Ei 'history|id_(rsa|ed25519)|\.kdbx|hosts\.yml|auth\.json|\.env' && bad=1
exit $bad
