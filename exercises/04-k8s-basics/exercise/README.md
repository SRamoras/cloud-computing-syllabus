# Exercise 04 — Kubernetes basics

The manifests are in `k8s/`: a Deployment and a ClusterIP Service for vote (3 replicas) and for result (1 replica). Both Services listen on port 80 and forward to port 8080 of the containers.

`vote/`, `result/` and `worker/` are the services of exercise 02.

## Run it

It needs the `lab` cluster of the session 04 tutorial. From the root of the repository (on macOS, `load-images.sh` needs a recent bash, `brew install bash`):

```bash
cd exercises/04-k8s-basics/exercise
docker build -t vote:1.0 --build-arg APP_VERSION=1.0 ./vote
docker build -t vote:2.0 --build-arg APP_VERSION=2.0 ./vote
docker build -t result:1.0 ./result
bash ../../../scripts/load-images.sh lab vote:1.0 vote:2.0 result:1.0
kubectl config use-context lab
kubectl apply -f k8s/
```

The commands below run from the same folder. The first `apply`:

```
$ kubectl apply -f k8s/
deployment.apps/result created
service/result created
deployment.apps/vote created
service/vote created
```

## Task 3 — The vote Service answers

A temporary Pod requests `http://vote`, the DNS name of the Service. The `sleep` gives the terminal time to attach before the output is printed.

```
$ kubectl run tmp --rm -it --restart=Never --image=curlimages/curl:8.23.0 -- sh -c 'sleep 2; curl -s http://vote'
<!doctype html>
...
    <title>Cats vs Dogs!</title>
...
        <div id="hostname">Version 1.0, processed by container ID vote-6c8d466ff4-sjfgb</div>
...
```

## Task 4 — Update to 2.0 and roll back to 1.0

Update: change the image to `vote:2.0` in `k8s/vote.yaml` and apply it.

```
$ kubectl apply -f k8s/vote.yaml
$ kubectl rollout status deployment/vote
deployment "vote" successfully rolled out
```

The page requested from a temporary Pod, as in task 3:

```
        <div id="hostname">Version 2.0, processed by container ID vote-6c6c957d79-c9z8r</div>
```

Rollback:

```
$ kubectl rollout undo deployment/vote
deployment.apps/vote rolled back

$ kubectl rollout history deployment/vote
deployment.apps/vote 
REVISION  CHANGE-CAUSE
2         <none>
3         <none>
```

Revision 2 is `vote:2.0`. Revision 3 is the rollback to `vote:1.0`: it reuses the template of revision 1, which is why 1 is no longer listed.

`rollout undo` changes the cluster but not the file, so `k8s/vote.yaml` was set back to `vote:1.0` and applied again.

## Task 5 — Deleting a vote Pod

```
$ kubectl get pods -l app=vote
NAME                    READY   STATUS    RESTARTS   AGE
vote-6c8d466ff4-bzwk8   1/1     Running   0          36s
vote-6c8d466ff4-sjfgb   1/1     Running   0          35s
vote-6c8d466ff4-tghlc   1/1     Running   0          36s

$ kubectl delete pod vote-6c8d466ff4-bzwk8
pod "vote-6c8d466ff4-bzwk8" deleted from default namespace

$ kubectl get pods -l app=vote
NAME                    READY   STATUS    RESTARTS   AGE
vote-6c8d466ff4-hdpf9   1/1     Running   0          1s
vote-6c8d466ff4-sjfgb   1/1     Running   0          56s
vote-6c8d466ff4-tghlc   1/1     Running   0          57s
```

A new Pod replaces the deleted one almost immediately, with a new name and a new IP. The other two are not touched.

The **ReplicaSet** (`vote-6c8d466ff4`) creates it: it saw 2 Pods instead of the 3 it must keep. The Deployment does not create Pods itself; it manages the ReplicaSets, one for each version. The Service finds the new Pod by its label, `app: vote`.

## AI usage

I used Claude Code (Anthropic).

- **What it did:** it wrote `k8s/vote.yaml`, `k8s/result.yaml` and this README, helped me create the cluster on macOS, and explained the steps of tasks 4 and 5.
- **What I did:** I created the cluster, updated vote to 2.0, rolled it back, and deleted the Pod. The outputs of tasks 4 and 5 are from my terminal.
- **What I changed:** the image tag in `k8s/vote.yaml`, for the update and to go back to 1.0.
