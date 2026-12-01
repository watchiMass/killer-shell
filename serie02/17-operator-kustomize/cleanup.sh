#!/usr/bin/env bash
set -euo pipefail

echo "Cleaning exercise serie02/17-operator-kustomize"
kubectl delete namespace operator-prod --ignore-not-found >/dev/null 2>&1 || true
kubectl delete crd students.example.com professors.example.com --ignore-not-found >/dev/null 2>&1 || true
