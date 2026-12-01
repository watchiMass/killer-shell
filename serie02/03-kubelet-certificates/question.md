# Question 3 | Kubelet client/server cert info

Node `node01` has been added to the cluster using kubeadm and TLS bootstrapping.

Find the Issuer and Extended Key Usage values on `node01` for:

- Kubelet Client Certificate, the one used for outgoing connections to the kube-apiserver
- Kubelet Server Certificate, the one used for incoming connections from the kube-apiserver

Write the information into the file `/opt/course/3/certificate-info.txt`.
