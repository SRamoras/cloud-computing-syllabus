# Challenge 05 — PostgreSQL as a StatefulSet

`k8s/` is a copy of exercise 05 where only `db.yaml` changed. It now creates:

- the **StatefulSet** `db`, with 1 replica and `volumeClaimTemplates` instead of a separate PVC;
- the **headless Service** `db-headless` (`clusterIP: None`), which gives each Pod its own DNS name;
- the **Service** `db`, which the app already used (`PGHOST: db`). It selects only the Pod `db-0`.

## Run it

It needs the `lab` cluster prepared as in exercise 05 (images loaded, `local-path` as the default StorageClass). It runs in its own namespace, so it does not touch the exercise. From the root of the repository:

```bash
kubectl config use-context lab
kubectl create namespace ch05
kubectl config set-context --current --namespace=ch05
kubectl create secret generic redis --from-literal=password=<choose one>
kubectl create secret generic db --from-literal=password=<choose one>
kubectl apply -f sessions/05-k8s-config/redis.yaml
kubectl apply -f exercises/05-k8s-config/challenge/k8s/
kubectl rollout status statefulset/db
```

To clean up: `kubectl delete namespace ch05`, then `kubectl config set-context --current --namespace=default`.

## Comparison

| | Deployment (exercise 05) | StatefulSet |
|---|---|---|
| Pod name | random: `db-5b7dc559f8-whgqx` | fixed: `db-0` |
| Name after the Pod is deleted | a new one | the same |
| DNS name of one Pod | none | `db-0.db-headless` |
| PVC | `db-data`, written by hand in the manifest | `data-db-0`, created by the StatefulSet |
| PVC after deleting the Deployment / StatefulSet | stays | stays |
| PVC after `kubectl delete -f db.yaml` | deleted, it is in the file | stays, it is not in the file |
| Scaled to 2 | both Pods use the **same** volume | each Pod has its **own** volume |

### Pod names

Deployment:

```
$ kubectl delete pod -l app=db
pod "db-5b7dc559f8-whgqx" deleted from ch05 namespace

$ kubectl get pods -l app=db
NAME                  READY   STATUS    RESTARTS   AGE
db-5b7dc559f8-dnh6d   1/1     Running   0          2s
```

StatefulSet:

```
$ kubectl delete pod/db-0
pod "db-0" deleted from ch05 namespace

$ kubectl get pods -l app=db
NAME   READY   STATUS    RESTARTS   AGE
db-0   1/1     Running   0          2s
```

### Deleting the StatefulSet

The app had 5 votes. The Pod disappears and the PVC stays:

```
$ kubectl delete statefulset/db
statefulset.apps "db" deleted from ch05 namespace

$ kubectl get pods -l app=db
No resources found in ch05 namespace.

$ kubectl get pvc
NAME        STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-db-0   Bound    pvc-8bea0e60-0840-4a8b-873b-fbf5dec8071a   1Gi        RWO            local-path     <unset>                 59s
```

Created again, `db-0` finds the PVC with its name, and the votes are there (`c` is a temporary Pod with curl):

```
$ kubectl apply -f exercises/05-k8s-config/challenge/k8s/db.yaml
service/db-headless unchanged
service/db unchanged
statefulset.apps/db created

$ kubectl exec c -- curl -s http://result/api/results
{"a":3,"b":2,"total":5}
```

This is the default (`persistentVolumeClaimRetentionPolicy: Retain`). To delete the data, delete the PVC.

### Scaling to 2

StatefulSet: a second PVC is created, and here the two Pods are on different nodes.

```
$ kubectl scale statefulset/db --replicas=2
statefulset.apps/db scaled

$ kubectl get pods -l app=db -o wide
NAME   READY   STATUS    RESTARTS   AGE    IP               NODE      NOMINATED NODE   READINESS GATES
db-0   1/1     Running   0          107s   10.244.104.115   lab-m02   <none>           <none>
db-1   1/1     Running   0          88s    10.244.77.118    lab       <none>           <none>

$ kubectl get pvc
NAME        STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
data-db-0   Bound    pvc-8bea0e60-0840-4a8b-873b-fbf5dec8071a   1Gi        RWO            local-path     <unset>                 2m46s
data-db-1   Bound    pvc-4c7a8d78-6d2e-42c5-b725-3cbd6aa318b0   1Gi        RWO            local-path     <unset>                 88s
```

**`db-1` is not a copy of `db-0`.** It is another, empty database: a StatefulSet does not replicate data.

```
$ kubectl exec db-0 -- psql -U postgres -Atc 'select count(*) from votes'
5

$ kubectl exec db-1 -- psql -U postgres -Atc 'select count(*) from votes'
ERROR:  relation "votes" does not exist
```

That is why the Service `db` selects only `db-0`. If it selected both, some of the app's connections would go to the empty database. The endpoints show the difference:

```
$ kubectl get endpointslices -l kubernetes.io/service-name=db
NAME       ADDRESSTYPE   PORTS   ENDPOINTS        AGE
db-fbjhf   IPv4          5432    10.244.104.115   2m47s

$ kubectl get endpointslices -l kubernetes.io/service-name=db-headless
NAME                ADDRESSTYPE   PORTS   ENDPOINTS                      AGE
db-headless-qwqbn   IPv4          5432    10.244.104.115,10.244.77.118   2m48s
```

Scaled back to 1, `db-1` is removed, its PVC `data-db-1` stays, and the app still has its 5 votes.

Deployment: there is still one PVC, and both Pods run on it.

```
$ kubectl scale deployment/db --replicas=2
deployment.apps/db scaled

$ kubectl get pods -l app=db -o wide
NAME                  READY   STATUS    RESTARTS   AGE   IP              NODE      NOMINATED NODE   READINESS GATES
db-5b7dc559f8-dnh6d   1/1     Running   0          28s   10.244.104.83   lab-m02   <none>           <none>
db-5b7dc559f8-kxvlf   1/1     Running   0          26s   10.244.104.66   lab-m02   <none>           <none>

$ kubectl get pvc
NAME      STATUS   VOLUME                                     CAPACITY   ACCESS MODES   STORAGECLASS   VOLUMEATTRIBUTESCLASS   AGE
db-data   Bound    pvc-6f19e620-5d0d-41b9-8f66-6cbc3d5313b7   1Gi        RWO            local-path     <unset>                 96s
```

**This is dangerous, and nothing stops it.** Two PostgreSQL servers write to the same files, which corrupts the data, and Kubernetes shows both as `Running` and ready. The log of the second one shows it doing crash recovery on files the first one was using:

```
LOG:  redo starts at 0/1799C38
LOG:  redo done at 0/179C2A8 ...
LOG:  database system is ready to accept connections
```

`ReadWriteOnce` does not prevent it, because it means one *node*, not one Pod, and both Pods are on the node of the volume. `strategy: Recreate` does not either: it only applies to updates. The access mode that allows a single Pod is `ReadWriteOncePod`, if the storage supports it.

## When I would choose each one

**Deployment** when the Pods are interchangeable and keep nothing: vote, result, worker. Any Pod can replace any other, and new ones can start all at once.

**StatefulSet** when each Pod has its own data or needs a fixed name: databases, queues, clusters whose members must find each other. Even with 1 replica I would choose it for PostgreSQL: scaling by mistake gives an empty second database instead of two servers on the same files, and deleting the manifest does not delete the data.

A StatefulSet gives names and volumes, not replication, backups or failover. Those have to be set up in PostgreSQL, or left to an operator or a managed database.

## AI usage

I used Claude Code (Anthropic). It did this challenge: it changed `db.yaml`, ran the comparison in the cluster and wrote this README. I have not changed what it wrote.
