# Question 2 | Create a Static Pod and Service

- Create a Static Pod named `my-static-pod` in Namespace `default` on the controlplane node. It should use image `nginx:1-alpine` and have resource requests for `10m` CPU and `20Mi` memory.
- Create a NodePort Service named `static-pod-service` which exposes that static Pod on port `80`.
