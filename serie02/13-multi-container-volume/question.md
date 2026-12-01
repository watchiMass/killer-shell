# Question 13 | Multi Containers and Pod shared Volume

Create a Pod with multiple containers named `multi-container-playground` in Namespace `default`:

- It should have a volume attached and mounted into each container. The volume should not be persisted or shared with other Pods.
- Container `c1` with image `nginx:1-alpine` should have the name of the node where its Pod is running available as the environment variable `MY_NODE_NAME`.
- Container `c2` with image `busybox:1` should write the output of the `date` command every second into the shared volume, in the file `date.log`.
- Container `c3` with image `busybox:1` should constantly write the content of `date.log` from the shared volume to stdout.
