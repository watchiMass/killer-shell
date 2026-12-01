#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

CERT=/etc/kubernetes/pki/apiserver.crt
F=/opt/course/14/expiration
S=/opt/course/14/kubeadm-renew-certs.sh

[ -f "$CERT" ] || fail "certificate $CERT not found; run this check on the controlplane"
[ -f "$F" ] || fail "missing $F"
[ -s "$F" ] || fail "$F is empty"
[ -f "$S" ] || fail "missing $S"

actual="$(openssl x509 -enddate -noout -in "$CERT" | sed 's/^notAfter=//')"
year="$(date -d "$actual" +%Y 2>/dev/null || true)"
month="$(date -d "$actual" +%b 2>/dev/null || true)"

[ -n "$year" ] || fail "could not read the certificate expiration date"
grep -q "$year" "$F" || fail "expiration year $year not found in $F"
grep -qi "$month" "$F" || fail "expiration month $month not found in $F"

grep -Eq 'kubeadm[[:space:]]+certs[[:space:]]+renew[[:space:]]+apiserver' "$S" \
  || fail "$S must contain the command 'kubeadm certs renew apiserver'"

echo "Validation passed"
