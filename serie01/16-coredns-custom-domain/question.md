# Question 16 | Update CoreDNS Configuration

The CoreDNS configuration in the cluster needs to be updated:

- Make a backup of the existing configuration YAML and store it at `/opt/course/16/coredns_backup.yaml`. You should be able to fast-recover from the backup.
- Update the CoreDNS configuration in the cluster so that DNS resolution for `SERVICE.NAMESPACE.custom-domain` works exactly like, and in addition to, `SERVICE.NAMESPACE.cluster.local`.
- Test your configuration, for example from a Pod with image `busybox:1`. These commands should result in an IP address:
  ```bash
  nslookup kubernetes.default.svc.cluster.local
  nslookup kubernetes.default.svc.custom-domain
  ```
