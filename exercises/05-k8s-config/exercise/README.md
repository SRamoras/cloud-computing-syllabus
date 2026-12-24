# Exercise 05 — Configuration, probes and storage

| File | What it creates |
|---|---|
| `k8s/config.yaml` | ConfigMap `app-config`, shared by vote, result, worker and PostgreSQL. No passwords. |
| `k8s/vote.yaml`, `k8s/result.yaml` | Deployments with probes, requests and limits, and their Services. |
| `k8s/db.yaml` | PostgreSQL: PVC, Deployment (1 replica, `Recreate`) and the Service `db`. |
| `k8s/worker.yaml` | Deployment of worker. It has no port, so no Service and no HTTP probes. |
| `vote/`, `result/`, `worker/` | The services of exercise 02. |

## Run it

The passwords are in two Secrets, created with a command so that they never reach Git. Create them before applying the manifests.

It needs the `lab` cluster with `vote:1.0` and `result:1.0` loaded, as in exercise 04. From the root of the repository (on macOS, `load-images.sh` needs a recent bash, `brew install bash`):

```bash
cd exercises/05-k8s-config/exercise
docker build -t worker:1.0 ./worker
bash ../../../scripts/load-images.sh lab worker:1.0
kubectl config use-context lab
../../../sessions/05-k8s-config/storage.sh lab
kubectl create secret generic redis --from-literal=password=<choose one>
kubectl create secret generic db --from-literal=password=<choose one>
kubectl apply -f ../../../sessions/05-k8s-config/redis.yaml
kubectl apply -f k8s/
```

`REDIS_PORT` is set in the ConfigMap because the Service `redis` makes Kubernetes inject `REDIS_PORT=tcp://<ip>:6379`, which vote and worker reject.

## Task 5 — The votes survive the deletion of the PostgreSQL Pod

The Services listen on port 80. Local ports 5050 and 5051 are used because macOS (AirPlay) takes port 5000. Each command runs in its own terminal:

```
$ kubectl port-forward service/vote 5050:80
$ kubectl port-forward service/result 5051:80
```

Cast 5 votes. Without the cookie, each request counts as a new voter:

```
$ curl -s localhost:5051/api/results
{"a":0,"b":0,"total":0}

$ for v in a a a b b; do curl -s -o /dev/null -d "vote=$v" localhost:5050/; done

$ curl -s localhost:5051/api/results
{"a":3,"b":2,"total":5}
```

Delete the PostgreSQL Pod:

```
$ kubectl get pods -l app=db
NAME                  READY   STATUS    RESTARTS   AGE
db-5b7dc559f8-bxq48   1/1     Running   0          30s

$ kubectl delete pod/db-5b7dc559f8-bxq48
pod "db-5b7dc559f8-bxq48" deleted from default namespace

$ kubectl get pods -l app=db
NAME                  READY   STATUS    RESTARTS   AGE
db-5b7dc559f8-hfvvt   1/1     Running   0          1s
```

The new Pod has the same votes:

```
$ curl -s localhost:5051/api/results
{"a":3,"b":2,"total":5}

$ kubectl exec deployment/db -- psql -U postgres -c 'SELECT vote, count(*) FROM votes GROUP BY vote ORDER BY vote'
 vote | count 
------+-------
 a    |     3
 b    |     2
(2 rows)
```

A vote cast after that is counted too: `{"a":3,"b":3,"total":6}`.

The data is in the PVC `db-data`, not in the Pod. The new Pod mounts the same volume and PostgreSQL finds its files there. Deleting the PVC would delete the votes.

## AI usage

I used Claude Code (Anthropic).

- **What it did:** it wrote the manifests and this README, created the Secrets, deployed the app and ran the persistence test of task 5.
- **What I did:** I went through the files with it, to understand what goes in a ConfigMap and what goes in a Secret, what each object is for, and what happens on `kubectl apply`.
- **What I changed:** nothing in the files it wrote.
