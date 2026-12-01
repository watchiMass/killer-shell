# Question 9 | Kill Scheduler, Manual Scheduling

- Temporarily stop the kube-scheduler in a way that you can start it again afterwards.
- Create a single Pod named `manual-schedule` of image `httpd:2-alpine` and confirm it is created but not scheduled on any node.
- Now you are the scheduler and have all its power. Manually schedule that Pod on node `controlplane` and make sure it is running.
- Start the kube-scheduler again and confirm it is running correctly by creating a second Pod named `manual-schedule2` of image `httpd:2-alpine` and checking that it is running.
