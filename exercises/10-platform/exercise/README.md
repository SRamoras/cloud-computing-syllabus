# Exercise 10 — The platform

| Folder | What it has |
|---|---|
| `infra/cluster/` | The cluster `app-<workspace>`, from exercise 09, with 3072 MB of memory. Its outputs are the connection details. |
| `infra/platform/` | The namespace of the app, a read-only ServiceAccount (`rbac.tf`) and Envoy Gateway. It reads every cluster value from the state of `infra/cluster/`. |
| `k8s/` | The voting app of exercise 06, with a `securityContext` in vote, result and worker, and the GatewayClass. |

The cluster and the platform are two configurations because the kubernetes and helm providers need a cluster that already exists.

## Create everything

From the root of the repository.

1. The cluster:

   ```bash
   cd exercises/10-platform/exercise/infra/cluster
   terraform init
   terraform workspace select -or-create dev
   terraform apply
   kubectl get storageclass
   ```

   `local-path` must be the only default StorageClass.

2. Restart the cluster DNS:

   ```bash
   kubectl -n kube-system rollout status daemonset/calico-node
   kubectl -n kube-system rollout restart deployment/coredns
   kubectl -n kube-system rollout status deployment/coredns
   ```

   CoreDNS can start before Calico is ready. It then keeps an address outside the Calico network, no Pod gets an answer from it, and vote and result never become ready.

3. The platform:

   ```bash
   cd ../platform
   terraform init
   terraform workspace select -or-create dev
   terraform apply
   ```

4. The images and the app. On macOS, `load-images.sh` needs a recent bash (`brew install bash`):

   ```bash
   cd ../../../../..
   bash scripts/load-images.sh app-dev vote:1.0 result:1.0 worker:1.0
   kubectl create secret generic db -n voting --from-literal=password=<choose one>
   kubectl create secret generic redis -n voting --from-literal=password=<choose one>
   kubectl apply -n voting -f sessions/05-k8s-config/redis.yaml
   kubectl apply -n voting -f exercises/10-platform/exercise/k8s/
   ```

## Task 2 — What the ServiceAccount can do

```
$ kubectl auth can-i list pods -n voting --as=system:serviceaccount:voting:pod-reader
yes

$ kubectl auth can-i delete pods -n voting --as=system:serviceaccount:voting:pod-reader
no

$ kubectl auth can-i list secrets -n voting --as=system:serviceaccount:voting:pod-reader
no

$ kubectl auth can-i list pods -n default --as=system:serviceaccount:voting:pod-reader
no
```

It can read Pods and nothing else, and only in the namespace `voting`.

## Task 3 — vote and result answer through the Gateway

In a separate terminal:

```bash
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=voting,gateway.envoyproxy.io/owning-gateway-namespace=voting -o name)
kubectl -n envoy-gateway-system port-forward "$svc" 8080:80
```

```
$ curl -s -H 'Host: vote.localhost' http://localhost:8080 | grep -E '<title>|Version'
    <title>Cats vs Dogs!</title>
        <div id="hostname">Version 1.0, processed by container ID vote-7b8b59b745-jvppb</div>

$ curl -s -H 'Host: result.localhost' http://localhost:8080 | grep -oE '<title>[^<]*</title>'
<title>Cats vs Dogs -- Result</title>

$ curl -s -H 'Host: result.localhost' http://localhost:8080/api/results
{"a":0,"b":0,"total":0}

$ curl -s -o /dev/null -H 'Host: vote.localhost' -d vote=a http://localhost:8080/

$ curl -s -H 'Host: result.localhost' http://localhost:8080/api/results
{"a":1,"b":0,"total":1}
```

## Task 4 — Clean up

In the reverse order of creation: the app, the platform, the cluster. Terraform does not know about what `kubectl` created, so that goes first. From the root of the repository:

```bash
kubectl delete -n voting -f exercises/10-platform/exercise/k8s/
kubectl delete -n voting -f sessions/05-k8s-config/redis.yaml
kubectl delete secret -n voting db redis
cd exercises/10-platform/exercise/infra/platform
terraform destroy
cd ../cluster
terraform destroy
```

```
Destroy complete! Resources: 6 destroyed.     # platform
Destroy complete! Resources: 1 destroyed.     # cluster
```

`minikube profile list` no longer shows `app-dev`.

## AI usage

I used Claude Code (Anthropic).

- **What it did:** it wrote the Terraform configuration, the changes to the manifests and this README, ran the commands, and found the CoreDNS problem.
- **What I did:** I asked for the work and for it to be checked before the commit.
- **What I changed:** nothing in the files it wrote.
