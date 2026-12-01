# Question 6 | Storage, PV, PVC, Pod volume

- Create a new PersistentVolume named `safari-pv`. It should have:
  - capacity `2Gi`
  - accessMode `ReadWriteOnce`
  - `hostPath` `/Volumes/Data`
  - no `storageClassName` defined
- Create a new PersistentVolumeClaim in Namespace `project-t230` named `safari-pvc`. It should request `2Gi` storage, accessMode `ReadWriteOnce` and should not define a `storageClassName`. The PVC should bind to the PV correctly.
- Create a new Deployment `safari` in Namespace `project-t230` which mounts that volume at `/tmp/safari-data`. The Pods of that Deployment should use image `httpd:2-alpine`.
