# Question 20 | Change Service CIDR

Solve this question on the `controlplane`.

- Create a Pod named `check-ip` in Namespace `default` using image `httpd:2-alpine`.
- Expose it on port `80` as a ClusterIP Service named `check-ip-service`. Remember/output the IP of that Service.
- Change the Service CIDR to `11.96.0.0/12` for the cluster.
- Create a second Service named `check-ip-service2` pointing to the same Pod.
