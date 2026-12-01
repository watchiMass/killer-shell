#!/usr/bin/env bash
set -euo pipefail

K=/opt/course/1
fail() { echo "FAIL: $*" >&2; exit 1; }

[ -f "$K/contexts" ] || fail "missing $K/contexts"
[ -f "$K/current-context" ] || fail "missing $K/current-context"
[ -f "$K/cert" ] || fail "missing $K/cert"

diff -u <(printf 'context-a\ncontext-b\n') <(sort "$K/contexts") \
  || fail "contexts must contain context-a and context-b, one per line"

[ "$(tr -d '[:space:]' < "$K/current-context")" = "context-b" ] \
  || fail "current-context must be context-b"

[ "$(tr -d '[:space:]' < "$K/cert")" = "LIA CERTIFICATE" ] \
  || fail "cert must contain the base64-decoded client certificate"

echo "Validation passed"
