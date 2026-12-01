# Question 19 | Kube-Proxy iptables

Perform the following in Namespace `project-hamster`:

- Create Pod `p2-pod` with image `nginx:1-alpine`.
- Create Service `p2-service` which exposes the Pod internally in the cluster on port `3000` -> `80`.
- Write the iptables rules of node `node01` belonging to the created Service `p2-service` into the file `/opt/course/p2/iptables.txt`.
- Delete the Service and confirm that the iptables rules are gone again.
