# Question 14 | Check how long certificates are valid

Perform the following tasks on the `controlplane`:

- Check how long the kube-apiserver server certificate is valid using `openssl` or `cfssl`. Write the expiration date into `/opt/course/14/expiration`.
- Run the kubeadm command to list the expiration dates and confirm that both methods show the same one.
- Write the kubeadm command that would renew the kube-apiserver certificate into `/opt/course/14/kubeadm-renew-certs.sh`.
