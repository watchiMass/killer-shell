# Question 17 | Operator, CRDs, RBAC, Kustomize

There is a Kustomize config available at `/opt/course/17/operator`. It installs an operator which works with different CRDs. It has been deployed like this:

```bash
kubectl kustomize /opt/course/17/operator/prod | kubectl apply -f -
```

Perform the following changes in the Kustomize base config:

- The operator needs to list certain CRDs. Check the logs to find out which ones and adjust the permissions for Role `operator-role`.
- Add a new Student resource called `student4` with any name and description.
- Deploy your Kustomize config changes to prod.
