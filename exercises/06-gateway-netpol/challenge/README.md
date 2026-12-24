# Challenge 06 — Canary release of vote

| File | What it is |
|---|---|
| `k8s/vote-v1.yaml` | Deployment and Service of `vote:1.0`, 3 replicas. |
| `k8s/vote-v2.yaml` | Deployment and Service of `vote:2.0`, 1 replica. |
| `k8s/gateway.yaml` | The Gateway and the route of result. |
| `routes/` | The route of `vote.localhost`, one file for each step: 90/10, 50/50 and 0/100. |
| `count.sh` | Sends requests through the Gateway and counts the answers of each version. |
| other files in `k8s/` | The rest of the app, copied from exercise 06. |

The Pods of both versions keep the label `app: vote`, so the NetworkPolicies of exercise 06 work without changes. The label `version` tells them apart, and each Service selects one version.

## Run it

It needs the `lab` cluster with Envoy Gateway, the GatewayClass `eg` and the images `vote:1.0` and `vote:2.0`. It runs in its own namespace, `canary`. From the root of the repository:

```bash
cd exercises/06-gateway-netpol/challenge
kubectl create namespace canary
kubectl create secret generic redis -n canary --from-literal=password=<choose one>
kubectl create secret generic db -n canary --from-literal=password=<choose one>
kubectl apply -n canary -f ../../../sessions/05-k8s-config/redis.yaml
kubectl apply -n canary -f k8s/ -f routes/1-90-10.yaml
```

Forward the Service of the Gateway, in a separate terminal:

```bash
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=voting,gateway.envoyproxy.io/owning-gateway-namespace=canary -o name)
kubectl -n envoy-gateway-system port-forward "$svc" 8080:80
```

`kubectl delete namespace canary` removes everything.

## Results

200 requests in each step:

| Step | Weights (1.0 / 2.0) | Answers from 1.0 | Answers from 2.0 |
|---|---|---|---|
| 1 | 90 / 10 | 179 | 21 |
| 2 | 50 / 50 | 100 | 100 |
| 3 | 0 / 100 | 0 | 200 |

```
$ kubectl apply -n canary -f routes/1-90-10.yaml
$ ./count.sh 200
 179 Version 1.0
  21 Version 2.0

$ kubectl apply -n canary -f routes/2-50-50.yaml
$ ./count.sh 200
 100 Version 1.0
 100 Version 2.0

$ kubectl apply -n canary -f routes/3-0-100.yaml
$ ./count.sh 200
 200 Version 2.0
```

## What this shows

- **The weights are probabilities, not a fixed turn.** Envoy chooses a version for each request, so 90/10 gave 179/21 and not 180/20. The second time I ran the same step it gave 182/18.
- **The weights decide, not the number of replicas.** In step 2 the single 2.0 Pod gets as many requests as the three 1.0 Pods together. Before giving more traffic to the new version, its Deployment must be scaled up.
- **Changing the weights restarts nothing.** Only the HTTPRoute changes, so going back is just as fast: apply the previous file. With a rolling update, going back means creating the old Pods again. After step 3, `vote-v1` receives nothing but keeps running, ready for that.
- **The split is per request, not per user.** The same person can see 1.0 and then 2.0 when the page is reloaded. That is fine here because both versions use the same Redis and accept the same votes. To keep each user in one version, the route would have to choose by a header or a cookie.

## AI usage

I used Claude Code (Anthropic). It did this challenge: it wrote the manifests and `count.sh`, ran the three steps and wrote this README. I have not changed what it wrote.
