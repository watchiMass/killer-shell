# Question 5 | Kustomize configure HPA Autoscaler

Previously the application `api-gateway` used an external autoscaler which should now be replaced with a HorizontalPodAutoscaler (HPA). The application has been deployed to Namespaces `api-gateway-staging` and `api-gateway-prod` like this:

```bash
kubectl kustomize /opt/course/5/api-gateway/staging | kubectl apply -f -
kubectl kustomize /opt/course/5/api-gateway/prod    | kubectl apply -f -
```

Using the Kustomize config at `/opt/course/5/api-gateway`, do the following:

- Remove the ConfigMap `horizontal-scaling-config` completely.
- Add an HPA named `api-gateway` for the Deployment `api-gateway` with min 2 and max 4 replicas. It should scale at 50% average CPU utilisation.
- In prod the HPA should have max 6 replicas.
- Apply your changes for staging and prod so they are reflected in the cluster.
