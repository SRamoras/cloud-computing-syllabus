# Challenge 10 — The voting app as a Helm chart, from Terraform

| Folder | What it has |
|---|---|
| `chart/voting/` | Helm chart with the whole app: vote, result, worker, Redis, PostgreSQL, the Gateway with its routes, and the NetworkPolicies. |
| `infra/cluster/` | The cluster, copied from exercise 10. |
| `infra/platform/` | The platform of exercise 10. New: `voting.tf`, which installs the chart, and the variables `vote_version` and `vote_replicas`. |

- **`values.yaml`** has the image tags, the vote options, the replicas of vote, the names of the Secrets, the host names and the size of the volume.
- **The passwords are not in the chart.** `voting.tf` generates them with `random_password` and creates the two Secrets; the chart only receives their names. They are in the Terraform state in plain text, which is one more reason not to commit it.
- **The order is in the code.** The chart has a Gateway, a type that only exists after Envoy Gateway is installed, so its `helm_release` has `depends_on`. On `destroy`, Terraform reverses the order.

## Create everything

From the root of the repository.

1. The cluster, and the CoreDNS restart explained in exercise 10:

   ```bash
   cd exercises/10-platform/challenge/infra/cluster
   terraform init
   terraform workspace select -or-create dev
   terraform apply
   kubectl -n kube-system rollout status daemonset/calico-node
   kubectl -n kube-system rollout restart deployment/coredns
   kubectl -n kube-system rollout status deployment/coredns
   ```

2. The images. They go **before** the platform now, because `apply` starts the Pods and waits for them. On macOS, `load-images.sh` needs a recent bash (`brew install bash`):

   ```bash
   cd ../../../../..
   bash scripts/load-images.sh app-dev vote:1.0 vote:2.0 result:1.0 worker:1.0
   ```

3. The platform and the app:

   ```bash
   cd exercises/10-platform/challenge/infra/platform
   terraform init
   terraform workspace select -or-create dev
   terraform apply
   ```

```
helm_release.envoy_gateway: Creation complete after 8s [id=eg]
helm_release.voting: Creating...
helm_release.voting: Creation complete after 18s [id=voting]

Apply complete! Resources: 11 added, 0 changed, 0 destroyed.

$ kubectl get pods -n voting
NAME                      READY   STATUS    RESTARTS   AGE
db-5b7dc559f8-fs6v4       1/1     Running   0          18s
redis-6b9d5979d8-sv9b2    1/1     Running   0          18s
result-bdb6c66bf-tr76t    1/1     Running   0          18s
vote-78b79774f-8bvgc      1/1     Running   0          18s
vote-78b79774f-g5x4v      1/1     Running   0          18s
vote-78b79774f-gdg59      1/1     Running   0          18s
worker-797f9b4df8-rggm6   1/1     Running   0          18s
```

## The app answers through the Gateway

In a separate terminal:

```bash
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=voting,gateway.envoyproxy.io/owning-gateway-namespace=voting -o name)
kubectl -n envoy-gateway-system port-forward "$svc" 8080:80
```

```
$ curl -s -H 'Host: vote.localhost' http://localhost:8080 | grep Version
        <div id="hostname">Version 1.0, processed by container ID vote-78b79774f-g5x4v</div>

$ curl -s -o /dev/null -H 'Host: vote.localhost' -d vote=a http://localhost:8080/

$ curl -s -H 'Host: result.localhost' http://localhost:8080/api/results
{"a":1,"b":0,"total":1}
```

## Task 3 — From 1.0 to 2.0 with a variable

```
$ terraform apply -var vote_version=2.0
...
      ~ values                     = [
...
              -   "vote": "1.0"
              +   "vote": "2.0"
...
Plan: 0 to add, 1 to change, 0 to destroy.
helm_release.voting: Modifying... [id=voting]
helm_release.voting: Modifications complete after 8s [id=voting]

$ kubectl get replicasets -n voting -l app=vote
NAME              DESIRED   CURRENT   READY   AGE
vote-78b79774f    0         0         0       38s
vote-854f96d68b   3         3         3       9s

$ helm history voting -n voting
REVISION	UPDATED                 	STATUS    	CHART       	APP VERSION	DESCRIPTION
1       	Thu Dec 24 16:33:31 2026	superseded	voting-0.1.0	           	Install complete
2       	Thu Dec 24 16:34:00 2026	deployed  	voting-0.1.0	           	Upgrade complete
```

The events of the Deployment show the rolling update: a new Pod is added, and when it is ready an old one is removed, three times. These are from a second run, on a new installation:

```
$ kubectl get events -n voting --field-selector involvedObject.kind=Deployment | grep vote
13s         Normal   ScalingReplicaSet   deployment/vote     Scaled up replica set vote-854f96d68b from 0 to 1
7s          Normal   ScalingReplicaSet   deployment/vote     Scaled down replica set vote-78b79774f from 3 to 2
7s          Normal   ScalingReplicaSet   deployment/vote     Scaled up replica set vote-854f96d68b from 1 to 2
6s          Normal   ScalingReplicaSet   deployment/vote     Scaled down replica set vote-78b79774f from 2 to 1
6s          Normal   ScalingReplicaSet   deployment/vote     Scaled up replica set vote-854f96d68b from 2 to 3
5s          Normal   ScalingReplicaSet   deployment/vote     Scaled down replica set vote-78b79774f from 1 to 0
```

The vote cast before the update is still counted after it.

I also requested the page in a loop during an update: from 1.0 to 2.0, 1 of 45 requests failed; in the opposite direction, none of 104. This fits what challenge 04 found: a readiness probe is not enough, and the old Pods also need a `preStop` pause, which this chart does not have.

`-var` is not remembered: the next `terraform apply` without it goes back to 1.0. To keep 2.0, change the default of `vote_version`.

## Task 4 — `destroy` alone

In exercise 10, three `kubectl delete` commands had to come first. Now Terraform created everything, so it removes everything:

```
$ terraform destroy
...
helm_release.voting: Destroying... [id=voting]
helm_release.voting: Destruction complete after 4s
helm_release.envoy_gateway: Destroying... [id=eg]
helm_release.envoy_gateway: Destruction complete after 0s
kubernetes_namespace_v1.app: Destruction complete after 6s
kubernetes_namespace_v1.gateway: Destruction complete after 13s

Destroy complete! Resources: 11 destroyed.

$ kubectl get namespaces
NAME                 STATUS   AGE
default              Active   2m8s
kube-node-lease      Active   2m8s
kube-public          Active   2m8s
kube-system          Active   2m8s
local-path-storage   Active   2m5s

$ kubectl get pv
No resources found

$ kubectl get gatewayclass
No resources found
```

**The votes go too.** The PVC of PostgreSQL is part of the chart, so `destroy` deletes it. Data that matters should have its volume outside the chart.

The cluster is a separate configuration and goes last:

```bash
cd ../cluster
terraform destroy
```

## AI usage

I used Claude Code (Anthropic). It did this challenge: it wrote the chart and the Terraform code, ran the commands and wrote this README. I have not changed what it wrote.
