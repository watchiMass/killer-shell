# Question 2 | CRD, Helm, cert-manager

Install cert-manager using Helm in Namespace `cert-manager`, then configure and create the ClusterIssuer CRD:

- Create Namespace `cert-manager`.
- Install the Helm chart `jetstack/cert-manager` (with `crds.enabled=true`) into the new Namespace. The Helm Release should be called `cert-manager`.
- Update the ClusterIssuer resource in `/opt/course/2/cluster-issuer.yaml` to include `crlDistributionPoints: ["http://example.com/crl"]` under `spec.selfSigned`.
- Create the ClusterIssuer resource from `/opt/course/2/cluster-issuer.yaml`.
