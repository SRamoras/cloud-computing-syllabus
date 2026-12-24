# Exercise 06 — Gateway and NetworkPolicies

The voting app of exercise 05, in its own namespace, `voting`. New files:

| File | What it creates |
|---|---|
| `k8s/gateway.yaml` | Gateway `voting` and two HTTPRoutes: `vote.localhost` to vote and `result.localhost` to result. |
| `k8s/netpol.yaml` | `deny-all-ingress`, and three policies that open only the connections the app needs. |

| Connection allowed | Port |
|---|---|
| worker, result → db | 5432 |
| vote, worker → redis | 6379 |
| namespace `envoy-gateway-system` → vote, result | 8080 |

The last rule uses port 8080, the port of the Pods, not port 80 of the Services: a NetworkPolicy applies to the Pods.

## Run it

It needs the `lab` cluster with the images `vote:1.0`, `result:1.0` and `worker:1.0` loaded, as in exercises 04 and 05, and Envoy Gateway with the GatewayClass `eg` of the session 06 tutorial. From the root of the repository:

```bash
cd exercises/06-gateway-netpol/exercise
kubectl config use-context lab
kubectl create namespace voting
kubectl create secret generic redis -n voting --from-literal=password=<choose one>
kubectl create secret generic db -n voting --from-literal=password=<choose one>
kubectl apply -n voting -f ../../../sessions/05-k8s-config/redis.yaml
kubectl apply -n voting -f k8s/
```

## Task 4 — Proof

Forward the Service that Envoy Gateway created, in a separate terminal:

```bash
svc=$(kubectl get service -n envoy-gateway-system \
  -l gateway.envoyproxy.io/owning-gateway-name=voting,gateway.envoyproxy.io/owning-gateway-namespace=voting -o name)
kubectl -n envoy-gateway-system port-forward "$svc" 8080:80
```

### Both pages answer through the Gateway

```
$ curl -s -H 'Host: vote.localhost' http://localhost:8080 | grep -E '<title>|Version'
    <title>Cats vs Dogs!</title>
        <div id="hostname">Version 1.0, processed by container ID vote-8484758d9c-7jqtk</div>

$ curl -s -H 'Host: result.localhost' http://localhost:8080 | grep -oE '<title>[^<]*</title>'
<title>Cats vs Dogs -- Result</title>
```

### A vote cast through the Gateway appears on result

```
$ curl -s -H 'Host: result.localhost' http://localhost:8080/api/results
{"a":1,"b":2,"total":3}

$ curl -s -o /dev/null -H 'Host: vote.localhost' -d vote=b http://localhost:8080/

$ curl -s -H 'Host: result.localhost' http://localhost:8080/api/results
{"a":1,"b":3,"total":4}
```

The vote goes through every allowed connection: Gateway → vote → redis → worker → db → result.

### A temporary Pod cannot connect to db

```
$ kubectl run -n voting tmp --rm -it --restart=Never --image=curlimages/curl:8.23.0 -- curl -m 3 telnet://db:5432
curl: (28) Connection timed out after 3001 milliseconds
```

Before the NetworkPolicies were applied, the same connection was open (`curl -v`):

```
*   Trying 10.102.115.185:5432...
* Established connection to db (10.102.115.185 port 5432) from 10.244.104.93 port 49586
```

The Pod has no label that a policy allows, so only `deny-all-ingress` applies to its traffic. The packets are dropped, not refused, which is why the connection times out.

## AI usage

I used Claude Code (Anthropic).

- **What it did:** it installed Envoy Gateway, wrote `k8s/gateway.yaml`, `k8s/netpol.yaml` and this README, and ran the tests of task 4.
- **What I did:** I opened the app through the Gateway from my machine, and went through with it how the Gateway chooses a Service by host name.
- **What I changed:** nothing in the files it wrote.
