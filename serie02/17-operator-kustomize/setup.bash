#!/usr/bin/env bash
set -euo pipefail

if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl is required" >&2
  exit 1
fi

mkdir -p /opt/course/17/operator/base /opt/course/17/operator/prod
kubectl create namespace operator-prod --dry-run=client -o yaml | kubectl apply -f - >/dev/null

cat >/opt/course/17/operator/base/crds.yaml <<'EOF'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: students.example.com
spec:
  group: example.com
  names:
    kind: Student
    plural: students
    singular: student
  scope: Namespaced
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            properties:
              name:
                type: string
              description:
                type: string
---
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: professors.example.com
spec:
  group: example.com
  names:
    kind: Professor
    plural: professors
    singular: professor
  scope: Namespaced
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            properties:
              name:
                type: string
EOF

cat >/opt/course/17/operator/base/rbac.yaml <<'EOF'
apiVersion: v1
kind: ServiceAccount
metadata:
  name: operator-sa
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: operator-role
rules:
- apiGroups: [""]
  resources: ["configmaps"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: operator-rolebinding
subjects:
- kind: ServiceAccount
  name: operator-sa
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: operator-role
EOF

cat >/opt/course/17/operator/base/deployment.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: operator
spec:
  replicas: 1
  selector:
    matchLabels:
      app: operator
  template:
    metadata:
      labels:
        app: operator
    spec:
      serviceAccountName: operator-sa
      containers:
      - name: operator
        image: busybox:1
        command:
        - sh
        - -c
        - |
          echo "operator: cannot list students.example.com"
          echo "operator: cannot list professors.example.com"
          sleep 3600
EOF

cat >/opt/course/17/operator/base/kustomization.yaml <<'EOF'
resources:
- crds.yaml
- rbac.yaml
- deployment.yaml
EOF

cat >/opt/course/17/operator/prod/kustomization.yaml <<'EOF'
resources:
- ../base
namespace: operator-prod
EOF

kubectl kustomize /opt/course/17/operator/prod | kubectl apply -f - >/dev/null
kubectl -n operator-prod rollout status deployment/operator --timeout=180s >/dev/null 2>&1 || true
