#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

F=/opt/course/p1/etcd-info.txt
CERT=/etc/kubernetes/pki/etcd/server.crt

[ -f "$F" ] || fail "missing $F"
[ -s "$F" ] || fail "$F is empty"
[ -f "$CERT" ] || fail "$CERT not found; run this check on the controlplane"

grep -q '/etc/kubernetes/pki/etcd/server.key' "$F" \
  || fail "$F does not contain the etcd server private key location"

actual="$(openssl x509 -enddate -noout -in "$CERT" | sed 's/^notAfter=//')"
year="$(date -d "$actual" +%Y 2>/dev/null || true)"
month="$(date -d "$actual" +%b 2>/dev/null || true)"
[ -n "$year" ] || fail "could not read the etcd server certificate expiration date"
grep -q "$year" "$F" || fail "expiration year $year not found in $F"
grep -qi "$month" "$F" || fail "expiration month $month not found in $F"

grep -Eqi 'client[^[:cntrl:]]*(cert|auth).*(yes|true|enabled)' "$F" \
  || fail "$F must state that client certificate authentication is enabled"

echo "Validation passed"
