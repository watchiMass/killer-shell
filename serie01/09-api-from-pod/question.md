# Question 9 | Contact K8s API from inside a Pod

There is a ServiceAccount `secret-reader` in Namespace `project-swan`.

- Create a Pod of image `nginx:1-alpine` named `api-contact` which uses this ServiceAccount.
- Exec into the Pod and use `curl` to manually query all Secrets in Namespace `project-swan` from the Kubernetes API.
- Write the result into the file `/opt/course/9/result.json`.
