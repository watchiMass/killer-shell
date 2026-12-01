# Question 17 | Find Container of Pod and check info

In Namespace `project-tiger`, create a Pod named `tigers-reunite` of image `httpd:2-alpine` with labels `pod=container` and `container=pod`.

- Find out on which node the Pod is scheduled.
- SSH into that node and find the containerd container belonging to that Pod.
- Using `crictl`:
  - Write the ID of the container and the `info.runtimeType` into `/opt/course/17/pod-container.txt`.
  - Write the logs of the container into `/opt/course/17/pod-container.log`.
