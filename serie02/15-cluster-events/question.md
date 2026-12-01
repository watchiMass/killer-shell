# Question 15 | Cluster Event Logging

- Write a `kubectl` command into `/opt/course/15/cluster_events.sh` which shows the latest events in the whole cluster, ordered by time (`metadata.creationTimestamp`).
- Delete the kube-proxy Pod and write the events this caused into `/opt/course/15/pod_kill.log` on the controlplane.
- Manually kill the containerd container of the kube-proxy Pod and write the events into `/opt/course/15/container_kill.log`.
