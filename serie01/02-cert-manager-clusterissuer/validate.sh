#!/usr/bin/env bash
set -euo pipefail

fail() { echo "FAIL: $*" >&2; exit 1; }

command -v helm >/dev/null 2>&1 || fail "helm is not installed"

kubectl get namespace cert-manager >/dev/null 2>&1 \
  || fail "Namespace cert-manager does not exist"

helm -n cert-manager list -q 2>/dev/null | grep -qx cert-manager \
  || fail "Helm release cert-manager not found in Namespace cert-manager"

kubectl get crd clusterissuers.cert-manager.io >/dev/null 2>&1 \
  || fail "cert-manager CRDs are not installed"

kubectl get clusterissuer selfsigned >/dev/null 2>&1 \
  || fail "ClusterIssuer selfsigned does not exist"

crl="$(kubectl get clusterissuer selfsigned -o jsonpath='{.spec.selfSigned.crlDistributionPoints[0]}')"
[ "$crl" = "http://example.com/crl" ] \
  || fail "ClusterIssuer selfsigned must have crlDistributionPoints[0]=http://example.com/crl (got: ${crl:-<empty>})"

echo "Validation passed"
