#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

TXT=""
if [ -f /opt/course/3/certificate-info.txt ]; then
  TXT="$(cat /opt/course/3/certificate-info.txt)"
elif ssh -o StrictHostKeyChecking=no node01 'test -f /opt/course/3/certificate-info.txt' >/dev/null 2>&1; then
  TXT="$(ssh -o StrictHostKeyChecking=no node01 'cat /opt/course/3/certificate-info.txt')"
else
  fail "missing /opt/course/3/certificate-info.txt (checked controlplane and node01)"
fi

[ -n "$TXT" ] || fail "certificate-info.txt is empty"

printf '%s\n' "$TXT" | grep -qi 'kubernetes' \
  || fail "certificate-info.txt does not contain the issuer 'kubernetes'"

printf '%s\n' "$TXT" | grep -Eqi 'client.?auth|TLS Web Client Authentication' \
  || fail "certificate-info.txt does not contain the client certificate EKU"

printf '%s\n' "$TXT" | grep -Eqi 'server.?auth|TLS Web Server Authentication' \
  || fail "certificate-info.txt does not contain the server certificate EKU"

echo "Validation passed"
