#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

V=/opt/course/7/etcd-version
S=/opt/course/7/etcd-snapshot.db

[ -f "$V" ] || fail "missing $V"
[ -s "$V" ] || fail "$V is empty"
grep -Eqi 'etcd' "$V" || fail "$V does not contain etcd version information"
grep -Eq '[0-9]+\.[0-9]+' "$V" || fail "$V does not contain a version number"

[ -f "$S" ] || fail "missing $S"
size="$(stat -c%s "$S" 2>/dev/null || echo 0)"
[ "$size" -gt 100000 ] || fail "$S is too small to be an etcd snapshot ($size bytes)"

if command -v etcdctl >/dev/null 2>&1; then
  if [ -r "$S" ]; then
    etcdctl snapshot status "$S" --write-out=table >/dev/null 2>&1 \
      || fail "$S is not a valid etcd snapshot (etcdctl snapshot status failed)"
  elif command -v sudo >/dev/null 2>&1 && sudo -n test -r "$S"; then
    sudo -n etcdctl snapshot status "$S" --write-out=table >/dev/null 2>&1 \
      || fail "$S is not a valid etcd snapshot (etcdctl snapshot status failed)"
  else
    fail "$S cannot be read by etcdctl or sudo"
  fi
fi

echo "Validation passed"
