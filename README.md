> [!IMPORTANT]
> The content of this file was co-authored with Claude Code. It helped me write this content with given restricted guidelines.
> Please open a PR or reach out to me if you find any error or missing piece or simply for any type of feedback.

# Cloud Computing Module

You will take a web application from source code to a running cluster, using the tools teams use today:

- **Docker** to build small, secure images
- **Docker Compose** to run every service on your machine with one command
- **Kubernetes** (minikube) to run the application in a cluster, configured, persistent, exposed and protected
- **Helm** to manage Kubernetes applications with charts
- **Terraform** to create that cluster as code, with one environment per workspace
- **Trivy** to scan images for vulnerabilities

In this module, what you launch matters less than how you launch it. Every exercise uses the same application, a voting app with five services, so that each one picks up where the previous one stopped: the images of exercise 01 end up in the cluster that Terraform creates in exercise 10.

Sessions 01 to 10 each have a demonstration, a guided practice and an individual exercise. Sessions 11 to 13 are for the individual module project, defined in [PROJECT.md](PROJECT.md): each student deploys a different open-source application.

## Getting started

The module environment is a dev container: a container with Docker, minikube, `kubectl`, Helm, Terraform and Trivy, at the versions everyone uses. On your machine you only need Docker and an editor that opens dev containers.

1. Fork this repository to your own GitHub account and clone your fork.
2. Install Docker Desktop (or Docker Engine on Linux) and VS Code with the Dev Containers extension.
3. Open the folder in VS Code and choose **Reopen in Container**. The first build takes a few minutes.
4. In the terminal of the dev container, check the tools:

   ```bash
   docker version
   minikube version
   kubectl version --client
   helm version
   terraform version
   trivy --version
   ```

The versions are pinned in `.devcontainer/devcontainer.json`. Do not change them: every command in this README assumes them.

### Keeping your fork up to date

Use Github to keep your fork up to date with the main repository:

You only write in `exercises/`.

## The voting app

`app/` holds the application you launch in every exercise. Read [app/README.md](app/README.md) before session 01: it lists the services, the ports and the environment variables each one reads.

```
 browser ──> vote ──> redis ──> worker ──> db (PostgreSQL) <── result <── browser
```

| Service | Language | Image |
|---------|----------|-------|
| vote | Python | you build it |
| result | Node.js | you build it |
| worker | Go | you build it |
| redis | | official `redis` |
| db | | official `postgres` |

`app/` has no Dockerfiles, Compose files or Kubernetes manifests. Writing them is the work of the exercises.

You may launch a different application instead (your Project I implementation ...) if it has at least three tiers (for example a web front end, an API or worker, and a database), and if in exercises 01 and 02 you build at least one of its images from source code, starting from a language base image (`python`, `node`, `php`, `golang`), not from a ready-made application image such as `wordpress`. Say so at the top of each exercise README, and adapt each task to it (ports, database, health checks). The reference solutions use the voting app only. This applies to exercises 01 to 10 only: in the project, the application is assigned (see [PROJECT.md](PROJECT.md)).

## Example code for each session

`sessions/NN-topic/` holds what the guided practice of the session builds, with a README that gives the commands to run it. It stops where the exercise starts: the session 01 folder has a first Dockerfile for vote, and writing the other two, with the multi-stage build, is the exercise.

`scripts/` has the helpers used across sessions:

- `load-images.sh <profile> [image ...]` pulls the images in `images.txt` and loads them into a minikube cluster, plus any image you name. Each minikube node has its own container runtime, so an image in the dev container's Docker does not reach the Pods until you load it.
- `07-prepare.sh` checks your cluster before the timed exercise of session 07.

## Submitting exercises and challenges

Sessions 01 to 10 each have one individual exercise and one challenge. Work in your fork and put each one in its own folder, using the folder given in the session:

```
exercises/
  01-dockerfile/
    exercise/
      README.md
      vote/
      result/
      worker/
    challenge/
      README.md
      ...
```

- Each exercise folder is self-contained. Copy what you need from the previous exercise (or from its reference solution in `solutions/`) into the new folder instead of changing the old one. The **Starting point** of each brief gives the command.
- The `README.md` in each folder is the entry point. It lists every file you submit, the exact commands to run them from the repository root, and the evidence the brief asks for.
- Paste command output as text in fenced code blocks. Use a screenshot only when the brief asks for one.
- Every README has an **AI usage** section: which tool you used, for what, and what you changed in what it gave you. AI is allowed in every exercise except exercise 07, which is done with the kubernetes.io documentation only.
- Never commit `.env`, Terraform state (`*.tfstate`, `.terraform/`), private keys or kubeconfig files. The `.gitignore` at the root already excludes them.
- An exercise is due at the start of the next session. Exercise 07 is due at the end of session 07.

Each brief has the same parts: **Goal**, **Starting point** (what you need before you start, with the commands to create it), **Tasks**, **Deliverables** (the files to submit) and **Done when** (how the answer is checked).

Each exercise is marked 0 (not submitted, or nothing runs), 1 (incomplete or with relevant errors) or 2 (complete and correct). The exercises are 30% of the module mark.

In exercises 04 to 10, the trainer checks one task live on your machine during the session. If the live check fails, that task does not count, even if your README shows it working. If you finish the exercise after the session, the output in your README counts, and the trainer may ask to see it running at the start of the next session.

If you miss a session, submit its exercise by the same deadline, starting from the reference solution of the previous exercise.

Challenges are optional and not marked. They have no reference solution. Use them to go further when you finish the exercise early.

Sessions 11 to 13 are dedicated to the module project, which is defined in [PROJECT.md](PROJECT.md). The project is 40% of the module mark.

## Sessions

- [Session 01: Images and the Dockerfile](#session-01-images-and-the-dockerfile)
- [Session 02: Image security](#session-02-image-security)
- [Session 03: Docker Compose](#session-03-docker-compose)
- [Session 04: Kubernetes I, Pods, Deployments and Services](#session-04-kubernetes-i-pods-deployments-and-services)
- [Session 05: Kubernetes II, configuration, probes and storage](#session-05-kubernetes-ii-configuration-probes-and-storage)
- [Session 06: Kubernetes III, Helm, Gateway API and NetworkPolicies](#session-06-kubernetes-iii-helm-gateway-api-and-networkpolicies)
- [Session 07: Kubernetes IV, scheduling, RBAC and securityContext](#session-07-kubernetes-iv-scheduling-rbac-and-securitycontext)
- [Session 08: Terraform I, infrastructure as code](#session-08-terraform-i-infrastructure-as-code)
- [Session 09: Terraform II, variables and workspaces](#session-09-terraform-ii-variables-and-workspaces)
- [Session 10: Terraform III, the platform](#session-10-terraform-iii-the-platform)
- [Sessions 11 to 13: Project](#sessions-11-to-13-project)

---

## Session 01: Images and the Dockerfile

### Theory

An image is a read-only file system plus the command to start. A container is a running process that uses that file system. The same image runs the same way on your machine, on a colleague's and in a cluster, because everything the process needs is inside it.

A Dockerfile builds an image one instruction at a time. `FROM` picks the starting image, `WORKDIR` sets the folder, `COPY` adds files from the build context, `RUN` runs a command at build time, `ENV` sets an environment variable, `ARG` sets a value that exists only during the build, `EXPOSE` documents the port, and `CMD` gives the command to start.

Each `COPY` and `RUN` creates a layer. Docker caches layers: if an instruction and everything before it are unchanged, the build reuses the cached layer. As soon as one layer changes, every layer after it is rebuilt. That is why the order matters. Dependencies change rarely and code changes all the time, so copy the dependency list and install it first, and copy the code last. With the code copied first, every one-line change reinstalls every dependency.

The build context is the folder you pass to `docker build`. Docker sends all of it to the builder before the first instruction runs. `.dockerignore` lists what to leave out: `.git`, virtual environments, `node_modules`, editor files. A smaller context builds faster, and a file that is not in the context cannot end up in the image by accident.

A multi-stage build uses several `FROM` instructions in one Dockerfile. The first stage has the compiler and the build tools; the last stage copies only the result from it (`COPY --from=build`). Compiled languages gain the most: a Go program needs the Go toolchain (hundreds of MB) to build, and nothing but its binary to run.

### Tutorial

Follow [sessions/01-dockerfile/README.md](sessions/01-dockerfile/README.md). It builds the vote service with the instructions in the right order and in the wrong order, and compares the rebuild time after a code change.

The commands you will use most:

```bash
docker build -t <name>:<tag> -f <Dockerfile> <context>
docker run --rm -p <machine port>:<container port> <name>:<tag>
docker exec -it <container> sh
docker image ls
docker history <name>:<tag>
```

### Exercise (individual)

Folder: `exercises/01-dockerfile/exercise/`

**Goal.** Package the three services you build yourself (vote, result and worker) as container images.

**Starting point.** Copy the source of the three services into your exercise folder:

```bash
mkdir -p exercises/01-dockerfile/exercise
cp -r app/vote app/result app/worker exercises/01-dockerfile/exercise/
```

**Tasks.**

1. Write `vote/Dockerfile`. Install the dependencies (`requirements.txt`) before copying the code. Start the service with uvicorn on port 8080 (`uvicorn vote.main:app`, see `vote/README.md`). Declare `ARG APP_VERSION` and pass it to `ENV APP_VERSION`, so the page shows the version given at build time.
2. Write `result/Dockerfile` as a multi-stage build. Copy `package.json` and `package-lock.json` and run `npm ci` before copying the code, then `npm run build`. The final stage contains only the standalone server that the build writes to `.next/standalone/`, with `.next/static/` and `public/` copied next to it, and sets `PORT=8080` (see `result/README.md`).
3. Write `worker/Dockerfile` as a multi-stage build. The build stage downloads the modules (`go mod download`) before copying the code and builds a static binary (`CGO_ENABLED=0`). The final stage contains only the binary.
4. Write a `.dockerignore` in each service folder that leaves out at least `.git`, `.venv`, `__pycache__`, `node_modules`, `.next` and editor files.
5. Measure and fill this table in the README:

   | Measure | Value |
   |---------|-------|
   | worker image size, single stage (build with the build stage only) | 755 MB (145 MB compressed) |
   | worker image size, multi-stage | 24.5 MB (7.88 MB compressed) |
   | vote rebuild time after changing `vote/main.py`, code copied before the install | 1m 17.9s (≈ 78 s) |
   | vote rebuild time after changing `vote/main.py`, code copied after the install | 0.52 s |

6. Build vote with `--build-arg APP_VERSION=1.0`, run it, and request the page.

**Deliverables.**

- `vote/`, `result/` and `worker/`, each with its `Dockerfile` and `.dockerignore`.
- `README.md` with the build commands, the table, and the command and output of the request in task 6.

**Done when.** The three images build from a clean clone with the commands in the README, the final worker image has no Go toolchain, the vote page shows `Version 1.0`, and the table is filled with measured values.

### Challenge (optional)

Folder: `exercises/01-dockerfile/challenge/`

**Goal.** Find out how small the vote image can get, and what you give up.

**Tasks.**

1. Build vote three ways: on `python:3.14-slim`, on `python:3.14-alpine`, and as a multi-stage build whose final stage is `gcr.io/distroless/python3-debian13` (install the dependencies into a virtual environment in the build stage and copy it).
2. For each, record the image size, the time of a clean build (`--no-cache`), and whether `docker exec -it <container> sh` works.
3. Explain which one you would use in production and why.

**Deliverables.** The three Dockerfiles and a `README.md` with the table and the explanation.

---

## Session 02: Image security

### Theory

By default, the process in a container runs as root. The container isolates it, but not completely: a root process that escapes the container, or that writes to a mounted volume, does so as root. `USER` in the Dockerfile makes the process run as a normal user. Create the user in the image, or use one the base image provides (UID 1000, called `node`, in the Node images; UID 65532 in the `:nonroot` distroless images). Write the numeric UID (`USER 1000`), not the name: Kubernetes can require non-root containers (`runAsNonRoot`, session 07), and it can only check a number.

Everything in the build context can end up in the image. A `.env` with a database password, an SSH key or the `.git` folder copied by `COPY . .` stays in that layer forever, even if a later `RUN rm` deletes it, because the earlier layer is still part of the image. Anyone who can pull the image can read it. `.dockerignore` keeps these files out of the build in the first place.

An image contains the operating system packages of its base image and the libraries of your application, and each can have known vulnerabilities (CVEs). A scanner such as Trivy compares the packages in the image with public vulnerability databases. `--severity CRITICAL,HIGH` shows only the serious ones, and `--ignore-unfixed` hides those without a fixed version, which you cannot do anything about yet. The most effective fix is usually the base image: a current `slim`, `alpine` or distroless image has fewer packages, and newer ones.

The vulnerability databases change every day, so a scan is a snapshot. Record the Trivy version and the date with every report.

Security tools are software too, and can be attacked: in March 2026, a release of Trivy itself was compromised. This module pins a verified version and checks its checksum when the dev container is created.

### Tutorial

Follow [sessions/02-image-security/README.md](sessions/02-image-security/README.md). It builds the result service from a deliberately bad Dockerfile and finds three problems: the process runs as root, a secrets file is inside the image, and the base image has fixable critical vulnerabilities.

```bash
docker run --rm <image> id
docker run --rm <image> ls -la
trivy image --severity CRITICAL,HIGH --ignore-unfixed <image>
trivy --version
```

### Exercise (individual)

Folder: `exercises/02-image-security/exercise/`

**Goal.** Make your three images run without root, carry no secrets and have no fixable critical vulnerabilities.

**Starting point.** Your exercise 01, or its reference solution:

```bash
cp -r exercises/01-dockerfile/exercise exercises/02-image-security/exercise
# or: cp -r solutions/01-dockerfile exercises/02-image-security/exercise
```

**Tasks.**

1. Make vote, result and worker run as a non-root user, given by its numeric UID in `USER`. Show it with `docker run --rm <image> id` for vote and result, and with `docker image inspect --format '{{.Config.User}}' <image>` for worker (a distroless image has no `id` command).
2. Extend each `.dockerignore` to leave out `.env`, `.git`, `*.pem` and `*.key`. Prove it: create a `result/.env` with a fake value, build result, and show that the file is not in the image.
3. Build result once with `FROM node:20` and save the Trivy report as `trivy-before.txt`. Change the base image and save the new report as `trivy-after.txt`. Use `--severity CRITICAL,HIGH --ignore-unfixed` for both. The final report has no `CRITICAL`.
4. Scan the final vote and worker images the same way and save the reports as `trivy-vote.txt` and `trivy-worker.txt`. Neither has a `CRITICAL`.
5. Write the Trivy version and the date of the scans in the README.

**Deliverables.**

- `vote/`, `result/`, `worker/` with the updated Dockerfiles and `.dockerignore` files.
- `trivy-before.txt`, `trivy-after.txt`, `trivy-vote.txt`, `trivy-worker.txt`.
- `README.md` with the output of task 1, the proof of task 2, and the version and date of task 5.

**Done when.** No image runs as root, the `.env` is not in the result image, none of the final reports has a `CRITICAL`, and the Trivy version is stated. The reports you submit are what counts: a vulnerability published after your submission does not count against you.

### Challenge (optional)

Folder: `exercises/02-image-security/challenge/`

**Goal.** Scan what the vulnerability scan does not see: the Dockerfile itself, and the list of what is inside the image.

**Tasks.**

1. Run `trivy config` on your three Dockerfiles. Fix every finding of severity `HIGH` or above, or explain why it does not apply.
2. Generate a software bill of materials (SBOM) for the result image with `trivy image --format cyclonedx --output result.sbom.json`. Then scan the SBOM file instead of the image (`trivy sbom result.sbom.json`) and compare with the image scan.
3. Explain in a few sentences when scanning an SBOM is more useful than scanning the image.

**Deliverables.** The fixed Dockerfiles, `result.sbom.json`, and a `README.md` with the findings, the fixes and the explanation.

---

## Session 03: Docker Compose

### Theory

An application with several services needs each container started with the right image, environment, network and volumes, in the right order. Typing `docker run` for each is slow and easy to get wrong. A `compose.yaml` file declares all of it, and `docker compose up` creates it.

Compose puts every service of a project on one network, where each service is reachable by its name: vote connects to `redis:6379` because the service is called `redis`. Only the ports you publish with `ports:` are reachable from your machine.

A named volume keeps the data of a service after its container is removed. Without one, `docker compose down` deletes the PostgreSQL data with the container. `docker compose down -v` deletes the volumes too.

Credentials do not belong in `compose.yaml`, which is committed to Git. Compose reads a `.env` file next to it and replaces `${VARIABLE}` in the file with its values. `.env` stays out of Git, and `.env.example` lists every variable with fake values so others know what to fill in.

`depends_on` alone only orders the start: the database container has started, not that the database accepts connections. A healthcheck is a command Compose runs inside the container at an interval; the container is `healthy` while the command succeeds. With `depends_on: { db: { condition: service_healthy } }`, a service waits until the database is ready. Slim images often have no `curl`, so a health check can use the language already in the image (`python -c` with `urllib`, `node -e` with `fetch`) or the tool of the service (`pg_isready`, `redis-cli ping`).

`docker compose up --scale vote=3` runs three containers of one service. Compose spreads the requests to the service name across them. Three containers cannot publish the same port on your machine, so a scaled service needs a different way in.

### Tutorial

Follow [sessions/03-compose/README.md](sessions/03-compose/README.md). It runs vote and Redis with a healthcheck and a dependency on it, and shows the error when you scale a service that publishes a fixed port.

```bash
docker compose up -d --build
docker compose ps
docker compose logs -f <service>
docker compose exec <service> sh
docker compose down -v
```

The dev container forwards ports 5000 and 5001 to your machine. Publish vote on 5000 and result on 5001.

### Exercise (individual)

Folder: `exercises/03-compose/exercise/`

**Goal.** Run the whole voting app with one command, with each service starting only when what it needs is ready.

**Starting point.** Your exercise 02, or its reference solution:

```bash
cp -r exercises/02-image-security/exercise exercises/03-compose/exercise
# or: cp -r solutions/02-image-security exercises/03-compose/exercise
```

**Tasks.**

1. Write `compose.yaml` with the five services: vote, result and worker built from your Dockerfiles, and redis and db from the official images at the versions in `images.txt`. Give the PostgreSQL data a named volume.
2. Put the credentials (PostgreSQL user and password, and a Redis password) in `.env`, outside Git, and list every variable in `.env.example`. Start Redis with the password (`--requirepass`) and pass it to vote and worker.
3. Add a healthcheck to redis, db, vote and result. vote starts when redis is healthy, result when db is healthy, and worker when both are.
4. Make `docker compose up -d --scale vote=3` work. In the README, explain how you solved the ports and how to reach vote and result, and show that requests are answered by different containers (the container ID at the bottom of the page).

**Deliverables.**

- `compose.yaml`, `.env.example`, and the service folders from exercise 02.
- `README.md` with the commands, the output of `docker compose ps` with every service `healthy`, and the answer to task 4.

**Done when.** From a clean clone, `cp .env.example .env` followed by `docker compose up -d --build` starts every service `healthy`, a vote cast on vote appears on result, and `--scale vote=3` runs without errors.

### Challenge (optional)

Folder: `exercises/03-compose/challenge/`

**Goal.** Put a reverse proxy in front of the scaled vote service and watch it spread the load.

**Tasks.**

1. Add an `nginx` service that is the only one publishing a port, and that forwards to `vote:8080`. Remove the published port from vote.
2. Scale vote to 3 and send traffic with the load generator in `app/seed/`, from your machine to the port nginx publishes (see `app/seed/README.md`).
3. Count how many requests each vote container answered (`docker compose logs vote`) and explain the result. Then find out how nginx resolves `vote` and what happens to that when you scale from 3 to 5 while nginx is running.

**Deliverables.** `compose.yaml`, the nginx configuration, and a `README.md` with the counts and the explanation.

---

## Session 04: Kubernetes I, Pods, Deployments and Services

### Theory

Compose runs containers on one machine. Kubernetes runs them on a cluster of machines (nodes), and keeps them running: if a container crashes or a node disappears, it starts the container again somewhere else.

A cluster has a **control plane** and **nodes**. The control plane holds the desired state and works towards it: the API server is the only entry point (`kubectl` talks to it), etcd stores the state, the scheduler chooses a node for each new Pod, and the controller manager runs the loops that compare the desired state with the real one. Each node runs the kubelet, which starts the containers the control plane assigns to it, and a container runtime.

You describe what you want in YAML manifests and apply them (`kubectl apply -f`). Kubernetes stores them and makes the cluster match. This is **declarative**: you say "3 replicas of vote:1.0", not "start a container". Creating resources with commands (`kubectl create deployment`, `kubectl run`) is **imperative**: quick to try, but there is no file to review, commit or apply again.

- A **Pod** is one or more containers that share an IP address. Pods are disposable: when one dies, it is not restarted elsewhere by itself.
- A **Deployment** keeps a number of identical Pods running. It creates a **ReplicaSet** for each version of the Pod template; the ReplicaSet creates the Pods and replaces any that disappear.
- A **Service** gives a stable name and IP to a changing set of Pods, chosen by label. A `ClusterIP` Service is reachable only inside the cluster, at `http://<service>` from the same namespace.

Changing the image of a Deployment starts a **rolling update**: a new ReplicaSet grows while the old one shrinks, a few Pods at a time, so the application keeps answering. The old ReplicaSet is kept, so `kubectl rollout undo` goes back in seconds.

Use explicit image tags (`vote:1.0`, never `latest`): with `latest`, you cannot tell which version is running, and a rollback has nothing to go back to. With minikube and the docker driver, the images you build are not in the cluster until you load them; `imagePullPolicy: IfNotPresent` uses the loaded image instead of trying to download it.

### Tutorial

Follow [sessions/04-k8s-basics/README.md](sessions/04-k8s-basics/README.md). It creates the `lab` cluster used until session 07, then runs nginx in a Deployment behind a Service, deletes a Pod, updates the image and rolls it back.

```bash
kubectl apply -f <file or folder>
kubectl get pods,deployments,replicasets,services -o wide
kubectl describe <kind> <name>
kubectl logs <pod>
kubectl rollout status|history|undo deployment/<name>
kubectl run tmp --rm -it --restart=Never --image=curlimages/curl:8.23.0 -- curl -s http://<service>
```

### Exercise (individual)

Folder: `exercises/04-k8s-basics/exercise/`

**Goal.** Run the front ends of the voting app in the cluster, update them without stopping them, and go back.

**Starting point.** The `lab` cluster from the tutorial, and your exercise 02. The cluster uses your Dockerfiles, not the Compose file, so exercise 03 is not needed here:

```bash
cp -r exercises/02-image-security/exercise exercises/04-k8s-basics/exercise
# or: cp -r solutions/02-image-security exercises/04-k8s-basics/exercise
```

Redis and PostgreSQL are not in the cluster yet. vote shows its page and fails only when you vote; result shows an empty page and logs `Waiting for db`. Both are expected until session 05.

**Tasks.**

1. Build `vote:1.0` and `vote:2.0` with `--build-arg APP_VERSION=1.0` and `2.0`, and `result:1.0`. Load them into the cluster:

   ```bash
   ./scripts/load-images.sh lab vote:1.0 vote:2.0 result:1.0
   ```

2. Write `k8s/vote.yaml` with a Deployment of 3 replicas of `vote:1.0` and a ClusterIP Service, and `k8s/result.yaml` with a Deployment of 1 replica of `result:1.0` and a ClusterIP Service. Use `imagePullPolicy: IfNotPresent`. Create everything with `kubectl apply -f k8s/`.
3. Show that the vote Service answers, from a temporary Pod that requests `http://vote` and gets the page with `Version 1.0`.
4. Update vote to `2.0`, then roll back to `1.0`. Paste the output of `kubectl rollout history deployment/vote`.
5. In the README, in a few lines: what happens when you delete one of the vote Pods, and which object creates the new one.

**Deliverables.**

- `k8s/vote.yaml`, `k8s/result.yaml`.
- `README.md` with the commands and outputs of tasks 3 and 4, and the answer to task 5.

**Done when.** Every resource is created from the YAML files, the vote Service answers by its DNS name, and the rollout history shows the update and the rollback. Live check: task 3.

### Challenge (optional)

Folder: `exercises/04-k8s-basics/challenge/`

**Goal.** Measure whether a rolling update really has no downtime.

**Tasks.**

1. From a temporary Pod, request `http://vote` in a loop (one request every 0.1 s) and count the failed requests, while you update vote from `1.0` to `2.0`.
2. Repeat with the rolling update strategy set to `maxUnavailable: 0, maxSurge: 1`, and then to `maxUnavailable: 2, maxSurge: 0`.
3. Explain the results. What would a readiness probe (session 05) change?

**Deliverables.** The manifests of each run, the loop you used, and a `README.md` with the counts and the explanation.

---

## Session 05: Kubernetes II, configuration, probes and storage

### Theory

The same image must run in every environment, so its configuration comes from outside: environment variables or files given to the container when it starts. A **ConfigMap** holds configuration (host names, options); a **Secret** holds credentials. Both can be injected as environment variables (`env.valueFrom`, `envFrom`) or mounted as files. Secrets are only base64-encoded, not encrypted, but they are kept apart from configuration so that access to them can be restricted (session 07) and they do not end up in logs or in Git.

Kubernetes knows a container's process is running, not that it works. **Probes** ask:

- a **readiness probe** decides whether the Pod receives traffic from its Service. A Pod that is starting or overloaded leaves the Service until it answers again;
- a **liveness probe** decides whether the container is restarted. Use it for a process that hangs without exiting, and give it enough time to start, or it restarts a slow container forever.

**Requests** are what the scheduler reserves for a container on a node; **limits** are the most it may use. A container above its memory limit is killed (`OOMKilled`); one above its CPU limit is slowed down. Without requests, the scheduler can put more on a node than it can hold.

A container's file system disappears with it. A **PersistentVolumeClaim** (PVC) asks for storage; a **StorageClass** says how it is created; the cluster binds the claim to a **PersistentVolume**. The volume outlives the Pod, so a database Pod can be deleted and its replacement finds the data.

On minikube with 2 nodes, the default storage provisioner creates the volume on one node without tying the Pod to it, so the database can restart on the other node, empty. This module uses `local-path` instead, which ties the Pod to the node of its volume. A volume on a node's disk is lost with the node; real clusters use network storage for that reason (session 07 shows the cost).

A database with one replica runs as a Deployment with the `Recreate` strategy: the old Pod stops before the new one starts, so two Pods never mount the same volume during an update. A **StatefulSet** is the object for databases with several replicas, each with its own volume and a stable name.

### Tutorial

Follow [sessions/05-k8s-config/README.md](sessions/05-k8s-config/README.md). It makes `local-path` the default StorageClass, shows a PVC outliving its Pod, and runs the Redis that the voting app uses from now on, configured from a ConfigMap and a Secret, with probes, requests and limits.

```bash
kubectl create secret generic <name> --from-literal=<key>=<value>
kubectl create configmap <name> --from-literal=<key>=<value> --dry-run=client -o yaml
kubectl get storageclass,pvc,pv
kubectl describe pod <pod>          # probes, limits, events
kubectl port-forward service/<service> <local port>:<service port>
```

### Exercise (individual)

Folder: `exercises/05-k8s-config/exercise/`

**Goal.** Run the whole voting app in the cluster, configured from outside the images, with the votes kept when the database Pod is replaced.

**Starting point.** The `lab` cluster with `local-path` as the default StorageClass and the Redis of the tutorial running, and your exercise 04:

```bash
cp -r exercises/04-k8s-basics/exercise exercises/05-k8s-config/exercise
# or: cp -r solutions/04-k8s-basics exercises/05-k8s-config/exercise
```

Build `worker:1.0` and load it into the cluster (`./scripts/load-images.sh lab worker:1.0`).

**Tasks.**

1. Create a ConfigMap with the configuration of vote, result and worker (`REDIS_HOST`, `PGHOST`, `PGDATABASE`, `PGUSER`, and the two vote options) and a Secret with `PGPASSWORD` (Redis already has its own). No credential goes in the ConfigMap.
2. Give vote and result a readiness probe and a liveness probe on port 8080, and requests and limits. Use the health endpoints both services provide, `/healthz` and `/readyz` (see `app/README.md`).
3. Run PostgreSQL in a Deployment with 1 replica and the `Recreate` strategy, its password from the Secret, its data on a PVC (mounted at `/var/lib/postgresql`) and a Service called `db`.
4. Run worker in a Deployment with its configuration from the ConfigMap and the Secrets, and requests and limits.
5. Prove persistence: cast votes on vote (`kubectl port-forward service/vote 5000:8080`), see them on result (`kubectl port-forward service/result 5001:8080`), delete the PostgreSQL Pod, and show that result still has the votes once the new Pod is ready.

**Deliverables.**

- The manifests in `k8s/` (`kubectl apply -f k8s/` creates everything except Redis).
- `README.md` with the commands and outputs of task 5.

**Done when.** A vote cast on vote appears on result, no credential is in a ConfigMap, the probes and limits are set, and the votes survive the deletion of the PostgreSQL Pod. Live check: task 5.

### Challenge (optional)

Folder: `exercises/05-k8s-config/challenge/`

**Goal.** Run PostgreSQL as a StatefulSet and compare it with your Deployment.

**Tasks.**

1. Replace the PostgreSQL Deployment with a StatefulSet of 1 replica that uses `volumeClaimTemplates` and a headless Service.
2. Compare, with commands and outputs: the Pod names, what happens to the PVC when you delete the StatefulSet, and what happens to the PVC when you scale it to 2.
3. Explain when you would choose each one.

**Deliverables.** The manifests and a `README.md` with the comparison.

---

## Session 06: Kubernetes III, Helm, Gateway API and NetworkPolicies

### Theory

**Helm** installs packaged applications (charts) into a cluster. A chart is a set of manifest templates plus default values; an installed copy is a **release**, which Helm can upgrade, roll back and uninstall as one unit. Always install a fixed chart version (`--version`), for the same reason you use explicit image tags.

A ClusterIP Service is only reachable inside the cluster. The **Gateway API** is the Kubernetes standard for bringing outside traffic in, in three roles:

- a **GatewayClass** names the implementation (here Envoy Gateway, installed with Helm);
- a **Gateway** is an entry point: a listener on a port, created by whoever runs the cluster;
- an **HTTPRoute** sends requests that match a host name or a path to a Service, written by whoever runs the application.

Envoy Gateway turns each Gateway into Envoy Pods and a Service in the `envoy-gateway-system` namespace. In the dev container, you reach that Service with `kubectl port-forward`, which the dev container forwards to your machine.

By default, any Pod can connect to any other Pod in the cluster. A **NetworkPolicy** restricts the traffic to the Pods it selects. The usual pattern is to deny all incoming traffic in a namespace, then allow each path the application needs, by label (`podSelector`), by namespace (`namespaceSelector`) and by port. NetworkPolicies need a network plugin that enforces them: that is why the `lab` cluster uses Calico. Without one, they are accepted and ignored.

### Tutorial

Follow [sessions/06-gateway-netpol/README.md](sessions/06-gateway-netpol/README.md). It installs Envoy Gateway with Helm, creates the GatewayClass `eg`, a Gateway and an HTTPRoute for the nginx of session 04, then closes the namespace with a NetworkPolicy and opens one path.

```bash
helm install <release> <chart> --version <version> -n <namespace> --create-namespace
helm list -A
kubectl get gatewayclass,gateway,httproute
kubectl describe httproute <name>          # Accepted, ResolvedRefs
kubectl get networkpolicy
```

### Exercise (individual)

Folder: `exercises/06-gateway-netpol/exercise/`

**Goal.** Expose vote and result through a Gateway, and allow only the connections the voting app needs.

**Starting point.** Envoy Gateway and the GatewayClass `eg` from the tutorial, and your exercise 05. From this exercise on, the voting app runs in its own namespace, `voting`:

```bash
cp -r exercises/05-k8s-config/exercise exercises/06-gateway-netpol/exercise
# or: cp -r solutions/05-k8s-config exercises/06-gateway-netpol/exercise
kubectl create namespace voting
```

Apply the Redis of the session 05 tutorial and your manifests in `voting` (`kubectl apply -n voting -f ...`), after creating the Secrets there too.

**Tasks.**

1. Create a Gateway in `voting` and two HTTPRoutes: `vote.localhost` to the vote Service and `result.localhost` to the result Service.
2. Create a NetworkPolicy that denies all incoming traffic in `voting`.
3. Allow only:
   - worker and result to db on port 5432;
   - vote and worker to redis on port 6379;
   - the namespace `envoy-gateway-system` to vote and result on port 8080.
4. Prove it in the README. Forward the Service that Envoy Gateway creates for your Gateway (replace `<gateway>` with its name):

   ```bash
   svc=$(kubectl get service -n envoy-gateway-system \
     -l gateway.envoyproxy.io/owning-gateway-name=<gateway>,gateway.envoyproxy.io/owning-gateway-namespace=voting -o name)
   kubectl -n envoy-gateway-system port-forward "$svc" 8080:80
   ```

   - `curl -H 'Host: vote.localhost' http://localhost:8080` and the same for result return each page through the Gateway;
   - a vote cast through the Gateway appears on result;
   - a temporary Pod in `voting` cannot connect to db on 5432 (`kubectl run -n voting tmp --rm -it --restart=Never --image=curlimages/curl:8.23.0 -- curl -m 3 telnet://db:5432`).

**Deliverables.**

- The manifests in `k8s/`, including the Gateway, the HTTPRoutes and the NetworkPolicies.
- `README.md` with the commands and outputs of task 4.

**Done when.** vote and result answer through the Gateway, votes still reach result, and the temporary Pod cannot reach the database. Live check: task 4.

The Envoy Pods are in another namespace. After you deny all incoming traffic in `voting`, the Gateway is blocked too until a rule allows `envoy-gateway-system` with a `namespaceSelector`.

### Challenge (optional)

Folder: `exercises/06-gateway-netpol/challenge/`

**Goal.** Release a new version of vote to a part of the users only (canary release).

**Tasks.**

1. Run `vote:1.0` and `vote:2.0` in two Deployments, each with its own Service.
2. Change the HTTPRoute of `vote.localhost` to send 90% of the requests to 1.0 and 10% to 2.0, with `weight` on each `backendRef`.
3. Send 200 requests through the Gateway, count the answers of each version, and then move to 50/50 and 0/100.

**Deliverables.** The manifests and a `README.md` with the counts of each step.

---

## Session 07: Kubernetes IV, scheduling, RBAC and securityContext

### Theory

The scheduler places each Pod on a node with enough free resources. You can steer it:

- a **label** on a node and a **nodeSelector** on a Pod put the Pod only on nodes with that label;
- a **taint** on a node keeps Pods away (`NoSchedule`) or evicts them (`NoExecute`), except Pods with a matching **toleration**. Taints reserve nodes; tolerations allow, but do not force, a Pod onto them.

To take a node out of service (an upgrade, a repair), `kubectl cordon` stops new Pods from being placed on it, and `kubectl drain` also evicts the Pods already there, which their controllers recreate on other nodes. `kubectl uncordon` puts the node back. A Pod whose volume lives on the drained node (local storage) cannot move and stays `Pending` until the node returns.

Every request to the API server has an identity. People use user accounts; Pods use **ServiceAccounts**. **RBAC** decides what each identity may do: a **Role** lists verbs on resources in one namespace (`get`, `list` and `watch` on `pods`), and a **RoleBinding** gives that Role to a subject. ClusterRole and ClusterRoleBinding do the same for the whole cluster. Give each identity only what it needs. `kubectl auth can-i <verb> <resource> --as=system:serviceaccount:<namespace>:<name>` checks the result.

A **securityContext** limits what a container may do: `runAsNonRoot: true` refuses to start an image that runs as root, `allowPrivilegeEscalation: false` stops the process from gaining more privileges than it started with, and `readOnlyRootFilesystem: true` makes the container's file system read-only. The images from session 02 already run as non-root; the cluster can now require it.

The exercise of this session follows the format of the CKA exam (Certified Kubernetes Administrator, from the Linux Foundation): practical tasks, in a terminal, against the clock, with the official documentation as the only help.

### Tutorial

Follow [sessions/07-scheduling-rbac/README.md](sessions/07-scheduling-rbac/README.md). It places Pods with a label and a toleration, drains a node, creates a ServiceAccount with read-only access to ConfigMaps, and starts a Pod with a securityContext that refuses root.

Before the session, check your cluster:

```bash
./scripts/07-prepare.sh lab
```

Fix everything it reports before the session starts. It checks the default StorageClass, the GatewayClass and the images, and creates the namespace `timed` with a Gateway for the exercise.

### Exercise (individual, timed)

Folder: `exercises/07-timed/exercise/`

**Goal.** Solve Kubernetes tasks from sessions 04 to 06 in a limited time, with only the documentation.

**Format.**

- 8 tasks in the namespace `timed`, in 60 minutes, on the `lab` cluster.
- Topics: Deployments, Services, rolling update and rollback, ConfigMaps and Secrets, probes and limits, PVCs, HTTPRoutes, NetworkPolicies.
- The only help allowed is the documentation at https://kubernetes.io/docs/. No AI, no notes, no earlier exercises.
- The trainer publishes the tasks at the start of the session, in `sessions/07-scheduling-rbac/timed-exercise.md`. Sync your fork to get them.

At the end of the 60 minutes, the trainer runs a verification script on your machine and records the result. Then commit its output as `exercises/07-timed/exercise/result.txt`. The recorded result is what counts.

**Done when.** 7 or 8 tasks are correct for a 2; 4 to 6 for a 1; fewer than 4 for a 0.

If you miss the session, you do the exercise at another time agreed with the trainer, with the same tasks and the same time.

### Challenge (optional)

Folder: `exercises/07-timed/challenge/`

**Goal.** Take a node out of service without taking the voting app down, and see what local storage costs.

**Starting point.** The voting app running in `voting` (exercise 06) on the 2-node `lab` cluster.

**Tasks.**

1. Label `lab-m02` and pin PostgreSQL to it with a `nodeSelector`. Taint `lab-m01` so only vote can run there, and add the toleration to vote.
2. Create a PodDisruptionBudget that keeps at least 2 vote Pods running.
3. Drain `lab-m02`. Record which Pods move, which stay `Pending`, and why. Check whether votes still reach result during the drain.
4. Uncordon the node and record how long the voting app takes to work again.

**Deliverables.** The manifests and a `README.md` with the commands, the outputs and the explanation.

---

## Session 08: Terraform I, infrastructure as code

### Theory

Until now you created the cluster with a command (`minikube start ...`). Nobody can review that command, and nobody can tell from it what exists now. **Infrastructure as code** (IaC) describes the infrastructure in files that live in Git: changes go through a pull request, the history says who changed what, and the same files create the same infrastructure again.

Terraform is declarative, like Kubernetes manifests: a `resource "minikube_cluster"` block says what must exist, and Terraform works out the steps. Its configuration language is HCL. The main blocks:

- `terraform` fixes the Terraform version (`required_version`) and the providers with their versions (`required_providers`);
- `provider` configures a plugin that talks to one platform (minikube, Kubernetes, AWS...);
- `resource` declares something to create;
- `output` exposes a value after `apply`. Mark it `sensitive` when it is a certificate or a password, so it is not printed.

The cycle: `terraform init` downloads the providers and writes `.terraform.lock.hcl` with their exact versions; `fmt` and `validate` check the files; `plan` compares the files with what exists and lists the changes; `apply` makes them; `destroy` removes everything.

Read every plan before applying it. Each resource has a symbol: `+` create, `~` update in place, `-/+` destroy and create again (replace), `-` destroy. Some arguments cannot change on an existing resource, so changing them replaces it. For a cluster, a replacement loses everything that was in it.

Terraform records what it created in the **state** (`terraform.tfstate`): the link between each block and the real object. Without the state, Terraform does not know the cluster exists. The state holds secrets (the cluster certificates) in plain text, so it never goes to Git; teams keep it in a remote backend. The lock file does go to Git, so everyone uses the same provider versions.

### Tutorial

Follow [sessions/08-terraform/README.md](sessions/08-terraform/README.md). It creates a 1-node cluster with the minikube provider, inspects the state, reads the plan of a change and destroys the cluster.

Delete the `lab` cluster of sessions 04 to 07 first, to free memory: `minikube delete -p lab`.

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
terraform state list
terraform show
terraform output
terraform destroy
```

### Exercise (individual)

Folder: `exercises/08-terraform/exercise/`

**Goal.** Create the cluster the voting app needs with Terraform, and destroy it without leaving anything behind.

**Starting point.** An empty folder:

```bash
mkdir -p exercises/08-terraform/exercise
```

**Tasks.**

1. Write `main.tf` with `required_version` and `required_providers` with fixed versions (an exact version, or a `~>` constraint on the patch level as in the tutorial; the lock file records the exact one), and a `minikube_cluster` named `app` with the docker driver, 2 nodes, the Calico CNI and the addon `storage-provisioner-rancher`. The addon `default-storageclass` must not be enabled (check with `minikube addons list -p app`).
2. Add outputs with the `host` of the cluster, and with the client certificate, client key and CA certificate marked `sensitive`.
3. Write a `.gitignore` that leaves out the state and `.terraform/`. Commit `.terraform.lock.hcl`.
4. In the README:
   - change `cpus`, `memory` or `nodes`, paste the plan, and explain whether the change is made in place or by replacement;
   - paste the output of `minikube profile list` after `terraform destroy`.

**Deliverables.**

- `main.tf`, `.terraform.lock.hcl`, `.gitignore`.
- `README.md` with the commands and the answers to task 4.

**Done when.** `terraform init` and `terraform apply` work on a clean clone, the cluster has 2 nodes, no state is in Git, and `destroy` leaves no cluster. Live check: task 1 (`kubectl get nodes` after `apply`).

### Challenge (optional)

Folder: `exercises/08-terraform/challenge/`

**Goal.** Change Terraform code without destroying what it manages.

**Tasks.**

1. Add `lifecycle { prevent_destroy = true }` to the cluster and show what `terraform destroy` does.
2. Rename the resource (`minikube_cluster.app` to `minikube_cluster.main`). Show the plan without anything else (the cluster would be replaced), then add a `moved` block and show that the plan has no changes.
3. Save a plan to a file (`terraform plan -out`), show it with `terraform show -json`, and use `jq` to list the addresses of the resources it would change.

**Deliverables.** `main.tf` and a `README.md` with the commands and outputs.

---

## Session 09: Terraform II, variables and workspaces

### Theory

Values written into a resource block cannot change without editing it. **Variables** make them inputs: each has a `type`, a `description` and optionally a `default` and a `validation` that rejects bad values before anything runs. Values come from `-var`, from `.tfvars` files or from `TF_VAR_<name>` environment variables. **Locals** are names for values computed inside the configuration, and **outputs** are what the configuration gives back.

A **workspace** is a separate state for the same configuration. `terraform workspace new dev` creates one, `select` switches, `list` and `show` tell you where you are. `terraform.workspace` holds the current name, so one configuration can create `app-dev` in one workspace and `app-staging` in another. With the local backend, each workspace keeps its state in `terraform.tfstate.d/<workspace>/`.

Put the differences between environments in one map in `locals`, indexed by `terraform.workspace`: each environment is one line, and there are no repeated blocks to keep in sync.

Workspaces share everything except the state: the same backend, the same credentials, the same code. The Terraform documentation advises against them when environments need different credentials or permissions. In cloud providers, production usually has its own folder, backend and account, so that a mistake in `dev` cannot reach it.

### Tutorial

Follow [sessions/09-workspaces/README.md](sessions/09-workspaces/README.md). It writes one file per workspace with values from a map in `locals`, and shows a validation rejecting a value. It uses a local file instead of a cluster, so each `apply` takes a second.

```bash
terraform workspace new|select|list|show|delete <name>
terraform workspace select -or-create <name>
terraform plan -var <name>=<value>
terraform apply -var-file=<file>.tfvars
```

### Exercise (individual)

Folder: `exercises/09-workspaces/exercise/`

**Goal.** Create a `dev` and a `staging` cluster from the same code.

**Starting point.** Your exercise 08, or its reference solution:

```bash
cp -r exercises/08-terraform/exercise exercises/09-workspaces/exercise
# or: cp -r solutions/08-terraform exercises/09-workspaces/exercise
```

**Tasks.**

1. Turn the values that change between environments into variables with `description` and `validation` (for example, the number of nodes must be between 1 and 3).
2. Add a map in `locals` indexed by `terraform.workspace`: `dev` with 1 node, `staging` with 2 nodes. The cluster name includes the workspace (`app-dev`, `app-staging`).
3. Apply and destroy each environment, one at a time. Paste the output of `terraform workspace list` and of `kubectl get nodes` in each.
4. In the README, in a few lines: one case where a workspace per environment is not enough, and what you would do instead.

**Deliverables.**

- `main.tf` (and any other `.tf` files), `.terraform.lock.hcl`, `.gitignore`.
- `README.md` with the outputs of task 3 and the answer to task 4.

**Done when.** Both environments are created from the same code with no block or value repeated per environment, and each has the right number of nodes. Live check: task 3 (`terraform workspace show` and the cluster name in `minikube profile list`).

Two minikube clusters at the same time use a lot of memory. Destroy one environment before creating the other.

### Challenge (optional)

Folder: `exercises/09-workspaces/challenge/`

**Goal.** Make the configuration refuse an unsafe production environment.

**Tasks.**

1. Add a third workspace, `prod`.
2. Add a `precondition` (in a `lifecycle` block) or a `check` block so that `plan` fails in `prod` when the cluster has fewer than 2 nodes, and passes in `dev` with 1.
3. Explain the difference between a `validation`, a `precondition` and a `check`, and when each one stops a run.

**Deliverables.** The `.tf` files and a `README.md` with the outputs and the explanation.

---

## Session 10: Terraform III, the platform

### Theory

The kubernetes and helm providers create resources inside a cluster. They need the cluster's address and certificates. Configuring them from a cluster created in the same `apply` breaks: when the cluster is being created, replaced or destroyed, the provider has nothing to connect to, and the plan or the destroy fails.

The solution is two configurations, each with its own state:

- `cluster/` creates the cluster and exposes its connection details as outputs;
- `platform/` reads those outputs with a `terraform_remote_state` data source and configures the kubernetes and helm providers with them.

Apply `cluster/` first and `platform/` second. With workspaces, both use the same workspace name, and `platform/` reads the state of that workspace (`workspace = terraform.workspace`).

The platform is what every application in the cluster needs before it arrives: namespaces, ServiceAccounts and their permissions, and shared components such as the Gateway controller. Terraform manages these. The application itself can still be applied with `kubectl` or Helm by the team that owns it, into the namespace the platform created.

Terraform knows only what it created. If you apply the application with `kubectl` and then destroy `platform/`, Terraform deletes the namespace and Envoy Gateway without knowing about the Pods, Gateways and routes inside, and the namespace can stay in `Terminating`. Clean up in the reverse order of creation: `kubectl delete` what you applied by hand, then `destroy` in `platform/`, then in `cluster/`.

### Tutorial

Follow [sessions/10-platform/README.md](sessions/10-platform/README.md). It creates a cluster in `cluster/`, then a namespace in `platform/` with the kubernetes provider configured from the cluster's state, and destroys both in order.

### Exercise (individual)

Folder: `exercises/10-platform/exercise/`

**Goal.** Create with Terraform the cluster and the platform the voting app needs, run the app on it, and remove everything cleanly.

**Starting point.** Your exercise 09 as `infra/cluster/`, and your exercise 06 manifests:

```bash
mkdir -p exercises/10-platform/exercise/infra
cp -r exercises/09-workspaces/exercise exercises/10-platform/exercise/infra/cluster
cp -r exercises/06-gateway-netpol/exercise/k8s exercises/10-platform/exercise/k8s
# or the same from solutions/09-workspaces and solutions/06-gateway-netpol
```

**Tasks.**

1. Write `infra/platform/`, which reads the cluster with `terraform_remote_state` and `workspace = terraform.workspace`, and configures the kubernetes and helm providers from it.
2. In `platform`, create:
   - the application namespace, with its name in a variable;
   - a ServiceAccount with a Role and a RoleBinding that allow only reading Pods in that namespace. Paste the output of `kubectl auth can-i` for an allowed and a denied action;
   - a `helm_release` of Envoy Gateway with a fixed chart version, in the namespace `envoy-gateway-system`.
3. Run the voting app in the namespace created by Terraform: load the images (`./scripts/load-images.sh app-dev vote:1.0 result:1.0 worker:1.0`), and apply your manifests with `kubectl apply -n <namespace>`. The new cluster has no GatewayClass: include it in your manifests. Check that `local-path` is its only default StorageClass (`kubectl get storageclass`); if not, run `./sessions/05-k8s-config/storage.sh app-dev`, or the PostgreSQL PVC stays `Pending`. Give vote, result and worker a securityContext with `runAsNonRoot: true` and `allowPrivilegeEscalation: false`. Show that vote and result answer through the Gateway.
4. Clean up `dev` without errors: `kubectl delete` of the application manifests, `destroy` in `platform`, then `destroy` in `cluster`. Write the commands, in order, in the README.

**Deliverables.**

- `infra/cluster/`, `infra/platform/` (with their lock files and `.gitignore`), `k8s/`.
- `README.md` with the commands in order, the output of `kubectl auth can-i`, the requests through the Gateway, and the clean-up.

**Done when.** `platform` takes every cluster value from `terraform_remote_state` (none copied by hand), the voting app answers through the Gateway in the namespace created by Terraform, and the clean-up runs without errors. Live check: task 3 (requests through the Gateway).

The exercise asks for `dev` only. A `staging` platform needs a second 2-node cluster, which does not fit in the session.

Likely mistakes: manifests that still create their own namespace, Envoy Gateway installed in another namespace (the NetworkPolicy of exercise 06 then blocks the Gateway), and images not loaded into the new cluster (`ErrImageNeverPull` or `ImagePullBackOff`).

### Challenge (optional)

Folder: `exercises/10-platform/challenge/`

**Goal.** Install the voting app as a Helm chart, from Terraform, so one `apply` and one `destroy` manage everything.

**Tasks.**

1. Write a Helm chart for the voting app (`helm create` gives the skeleton) with the image tags, the vote options and the replicas of vote in `values.yaml`.
2. Install it from `platform` with a `helm_release` that points to the local chart folder.
3. Change the vote version from `1.0` to `2.0` with a Terraform variable and show the rolling update.
4. Show that `terraform destroy` in `platform` now needs no `kubectl delete` before it.

**Deliverables.** The chart, the updated `infra/platform/`, and a `README.md` with the commands and outputs.

---

## Sessions 11 to 13: Project

### Theory

A database keeps its data on disk and is reached by a stable address. A Deployment gives its Pods random names, and all its replicas share the same PersistentVolumeClaim. A **StatefulSet** gives each Pod a stable identity instead:

- a fixed name, `<statefulset>-0`, `<statefulset>-1`, …, kept when the Pod is deleted and created again;
- a DNS name per Pod, `<pod>.<service>`, through a **headless Service** (`clusterIP: None`) named in `serviceName`;
- its own PersistentVolumeClaim, created from `volumeClaimTemplates`, that follows the Pod and is not deleted with the StatefulSet.

Pods start in order and stop in reverse order. That is why the database of your project runs as a StatefulSet, with one replica.

Documentation: [StatefulSets](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/) and the tutorial [StatefulSet Basics](https://kubernetes.io/docs/tutorials/stateful-application/basic-stateful-set/).

### Tutorial

Session 11: follow [sessions/11-statefulset/README.md](sessions/11-statefulset/README.md). Sessions 12 and 13 are support sessions for the project, with no new content.

### Exercise (individual)

The module project: read [PROJECT.md](PROJECT.md), then the brief of the application assigned to you in [briefs/](briefs/).

---

## Resources

Books:

- Nigel Poulton: *Docker Deep Dive*
- Nigel Poulton: *The Kubernetes Book*
- Yevgeniy Brikman: *Terraform: Up & Running*

Documentation:

- Docker: https://docs.docker.com/
- Trivy: https://trivy.dev/
- Kubernetes: https://kubernetes.io/docs/
- StatefulSets: https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/
- minikube: https://minikube.sigs.k8s.io/docs/
- Helm: https://helm.sh/docs/
- Gateway API: https://gateway-api.sigs.k8s.io/
- Envoy Gateway: https://gateway.envoyproxy.io/
- Terraform: https://developer.hashicorp.com/terraform
- minikube provider for Terraform: https://registry.terraform.io/providers/scott-the-programmer/minikube/latest
- Docker provider for Terraform: https://registry.terraform.io/providers/kreuzwerker/docker/latest
- CKA exam curriculum: https://github.com/cncf/curriculum

Application:

- Docker example-voting-app: https://github.com/dockersamples/example-voting-app

## Licence

GPL-3.0. See [LICENSE](LICENSE). The voting app in `app/` is Apache-2.0, see [app/LICENSE](app/LICENSE).
