# Challenge 04 — Does a rolling update really have no downtime

| File | Strategy | Readiness probe |
|---|---|---|
| `k8s/1-default.yaml` | default (25% / 25%) | no |
| `k8s/2-surge.yaml` | `maxUnavailable: 0, maxSurge: 1` | no |
| `k8s/3-unavailable.yaml` | `maxUnavailable: 2, maxSurge: 0` | no |
| `k8s/4-surge-probe.yaml` | as 2 | yes |
| `k8s/5-unavailable-probe.yaml` | as 3 | yes |
| `k8s/6-surge-probe-prestop.yaml` | as 2 | yes, plus a 5 s `preStop` pause |

- `loop.sh` is the loop. It runs in a temporary Pod and requests `http://vote`, waiting 0.1 s between requests.
- `measure.sh` deploys 1.0, starts the loop, updates to 2.0 and counts the requests that did not get a 200.

The tasks ask for runs 1 to 3. I added 4 to 6 to test the answer about the readiness probe.

## Run it

It needs the `lab` cluster with `vote:1.0` and `vote:2.0` loaded, as in exercise 04. From the root of the repository:

```bash
cd exercises/04-k8s-basics/challenge
kubectl --context lab create namespace ch04
for m in k8s/*.yaml; do ./measure.sh "$m" 3; done
kubectl --context lab delete namespace ch04
```

## Results

Three updates with each manifest, one at a time, after one update that was not counted:

| Manifest | Failed in each update | Total failed / requests |
|---|---|---|
| 1 default | 2, 5, 13 | 20 / 232 (9%) |
| 2 `0 / 1` | 2, 11, 4 | 17 / 218 (8%) |
| 3 `2 / 0` | 53, 29, 9 | 91 / 260 (35%) |
| 4 `0 / 1` + probe | 3, 2, 5 | 10 / 369 (3%) |
| 5 `2 / 0` + probe | 1, 5, 5 | 11 / 500 (2%) |
| 6 `0 / 1` + probe + `preStop` | 0, 0, 0 | **0 / 389** |

Almost every failure is curl exit code 7 (connection refused). The others are 28 (no answer in 2 s) and 56 (connection cut).

The numbers change a lot between updates of the same manifest: the computer was busy, and the time a Pod takes to start varied. Only the large differences mean something. The percentages also depend on how long each update took, because the loop runs until it ends.

## Explanation

**A rolling update alone has downtime.** Without a readiness probe, Kubernetes treats a Pod as ready when its container starts. uvicorn still needs a moment before it listens on port 8080. During that time the Service already sends requests to the Pod, and they are refused.

- **1 and 2 behave the same.** With 3 replicas, 25% unavailable rounds down to 0 and 25% surge rounds up to 1, so the default *is* `0 / 1`. One Pod is replaced at a time, but the old one is removed before the new one really answers.
- **3 is the worst.** Two of the three Pods are replaced at once, so for a moment only one Pod answers and most requests go to Pods that do not listen yet.

**What a readiness probe changes.** A new Pod only receives requests, and only counts as available, after the probe succeeds. That removes the failures at the start of a Pod: `2 / 0` went from 35% to 2%. But `2 / 0` still leaves a single Pod doing all the work during the update, which this small loop does not show and real traffic would.

**Why some requests still fail with the probe.** What is left is the *end* of the old Pods. When a Pod is deleted, two things start at the same time: the container gets SIGTERM and stops, and the nodes are told to stop sending it requests. If the container is faster, requests still arrive at a Pod that has closed its port. Run 6 tests this: with `preStop`, the old Pod keeps answering for 5 seconds before it stops, and no request failed in the three updates.

So an update without downtime needs three things: `maxUnavailable: 0`, a readiness probe, and a pause before the old Pods stop.

The probe uses `/healthz` because this challenge runs vote without Redis, and `/readyz` only succeeds when Redis answers. In the full app it should be `/readyz`, as in exercise 05.

## AI usage

I used Claude Code (Anthropic). It did this challenge: it wrote the manifests and the scripts, ran the measurements and wrote this README. I have not changed what it wrote.
