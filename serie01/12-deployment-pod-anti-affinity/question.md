# Question 12 | Deployment on all Nodes

Implement the following in Namespace `project-tiger`:

- Create a Deployment named `deploy-important` with 2 replicas.
- The Deployment and its Pods should have label `id=very-important`.
- First container named `container1` with image `nginx:1-alpine`.
- Second container named `container2` with image `registry.k8s.io/pause:3.10`.
- There should only ever be one Pod of that Deployment running on one node. Use `topologyKey: kubernetes.io/hostname` with a hard pod anti-affinity for this.
