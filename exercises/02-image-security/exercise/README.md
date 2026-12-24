# Exercise 02 — Image security

| File | What it is |
|---|---|
| `vote/`, `result/`, `worker/` | The three services, each with its `Dockerfile` and `.dockerignore`. |
| `trivy-before.txt` | Scan of result built on `node:20`. |
| `trivy-after.txt`, `trivy-vote.txt`, `trivy-worker.txt` | Scans of the three final images. |

## Build and scan

From the root of the repository:

```bash
cd exercises/02-image-security/exercise
docker build -t vote --build-arg APP_VERSION=1.0 ./vote
docker build -t result ./result
docker build -t worker ./worker

trivy image --severity CRITICAL,HIGH --ignore-unfixed --output trivy-after.txt result
trivy image --severity CRITICAL,HIGH --ignore-unfixed --output trivy-vote.txt vote
trivy image --severity CRITICAL,HIGH --ignore-unfixed --output trivy-worker.txt worker
```

The commands below run from the same folder.

## Task 1 — Non-root user

All three images set a numeric UID in `USER` (`USER 1000:1000`).

```
$ docker run --rm vote id
uid=1000 gid=1000 groups=1000

$ docker run --rm result id
uid=1000(node) gid=1000(node) groups=1000(node)

$ docker image inspect --format '{{.Config.User}}' worker
1000:1000
```

## Task 2 — No secrets in the image

Each `.dockerignore` leaves out `.env`, `.env.*`, `.git`, `*.pem` and `*.key`.

Proof with a fake `result/.env`:

```
$ echo 'SECRET=fake-value-123' > result/.env
$ docker build -t result ./result
...
 => CACHED [build 6/7] COPY . .
...
$ docker run --rm result ls -la /app
total 32
drwxr-xr-x    1 root     root          4096 Dec 17 19:56 .
drwxr-xr-x    1 root     root          4096 Dec 17 19:56 ..
drwxr-xr-x    1 node     node          4096 Dec 17 19:56 .next
drwxr-xr-x   27 node     node          4096 Dec 17 19:56 node_modules
-rw-r--r--    1 node     node          1258 Dec 17 19:56 package.json
drwxr-xr-x    2 node     node          4096 Dec 17 19:33 public
-rw-r--r--    1 node     node          7639 Dec 17 19:56 server.js

$ docker run --rm result sh -c 'find / -name ".env" 2>/dev/null'
(no output)
```

There is no `.env` in `/app` and `find` finds none anywhere in the image. `COPY . .` stayed cached after the `.env` was created, so the file never reached the build context.

## Tasks 3 and 4 — Vulnerability scans

All scans use `trivy image --severity CRITICAL,HIGH --ignore-unfixed <image>`.

| Report | Image | Base | OS packages | Language packages |
|---|---|---|---|---|
| `trivy-before.txt` | result | `node:20` (Debian 12) | 1695 (HIGH 1640, CRITICAL 55) | 37 (HIGH 35, CRITICAL 2) |
| `trivy-after.txt` | result | `node:24-alpine` (Alpine 3.25) | 3 (HIGH 3, CRITICAL 0) | 22 (HIGH 22, CRITICAL 0) |
| `trivy-vote.txt` | vote | `python:3.12-slim` (Debian 13) | 11 (HIGH 11, CRITICAL 0) | 0 |
| `trivy-worker.txt` | worker | `scratch` (Go binary) | — | 0 |

None of the final reports has a `CRITICAL`. The vote base changed from `python:3.16.0a2-trixie` (217 HIGH/CRITICAL, 1 CRITICAL) to `python:3.12-slim`, which also matches the Python version `requirements.txt` was compiled for.

## Task 5 — Trivy version and scan date

```
$ trivy --version
Version: 0.77.0
Vulnerability DB:
  Version: 2
  UpdatedAt: 2026-12-18 13:11:18 UTC
```

Scans run on **2026-12-18** (between 19:28 and 19:34 UTC).

## AI usage

I used Claude (Anthropic) to run the Trivy scans and to write this README, with its commands and outputs. I made the changes to the Dockerfiles and to the `.dockerignore` files myself.
