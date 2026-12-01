# Question 13 | Gateway API Ingress

The team from Project r500 wants to replace their Ingress (`networking.k8s.io`) with a Gateway API (`gateway.networking.k8s.io`) solution. The old Ingress is available at `/opt/course/13/ingress.yaml`.

Perform the following in Namespace `project-r500` and for the already existing Gateway `r500-gateway`:

- Create a new HTTPRoute named `traffic-director` which replicates the routes from the old Ingress.
- Extend the new HTTPRoute with path `/auto` which forwards to the `mobile` backend if the `User-Agent` is exactly `mobile`, and to the `desktop` backend otherwise.

The existing Gateway is reachable at `http://r500.gateway:30080`, so your implementation should work for these commands:

```bash
curl r500.gateway:30080/desktop
curl r500.gateway:30080/mobile
curl r500.gateway:30080/auto -H "User-Agent: mobile"
curl r500.gateway:30080/auto
```
