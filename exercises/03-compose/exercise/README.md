# Exercise 03 — Docker Compose

The whole voting app (vote, result, worker, Redis and PostgreSQL) runs with one command, and each service starts only when what it needs is ready.

## Run it

From the root of the repository:

```bash
cd exercises/03-compose/exercise
cp .env.example .env        # then set real passwords in .env
docker compose up -d --build
docker compose ps
```

- vote: http://localhost:5002 (with `--scale vote=3`: 5002, 5003 and 5004)
- result: http://localhost:5001

Scale vote to three containers:

```bash
docker compose up -d --scale vote=3
```

Stop and remove everything, volumes included:

```bash
docker compose down -v
```

## Task 1 — Five services

`compose.yaml` builds vote, result and worker from their Dockerfiles, and runs `redis:8.8.4-alpine` and `postgres:18.6-alpine`, the versions in `images.txt`. The PostgreSQL data lives in the named volume `db-data`, mounted at `/var/lib/postgresql` (from PostgreSQL 18 the image keeps its data in a versioned folder under it), so it survives `docker compose down`.

## Task 2 — Credentials

The credentials are in `.env`, which `.gitignore` keeps out of Git. `.env.example` lists every variable with fake values:

```
POSTGRES_USER=postgres
POSTGRES_PASSWORD=changeme
REDIS_PASSWORD=changeme2
```

Compose replaces `${VARIABLE}` in `compose.yaml` with the values from `.env`:

- db gets `POSTGRES_USER` and `POSTGRES_PASSWORD`; result and worker get the same values as `PGUSER` and `PGPASSWORD`, the names they read.
- Redis starts with `--requirepass ${REDIS_PASSWORD}`; vote and worker get it as `REDIS_PASSWORD`.

PostgreSQL reads `POSTGRES_USER` and `POSTGRES_PASSWORD` only when the volume is empty. After changing them, run `docker compose down -v` once.

## Task 3 — Healthchecks and start order

| Service | Healthcheck | Starts when |
|---------|-------------|-------------|
| redis | `redis-cli ping`, authenticated through `REDISCLI_AUTH` | — |
| db | `pg_isready -U $POSTGRES_USER` | — |
| vote | `python -c` with `urllib` on `/readyz` | redis is healthy |
| result | `node -e` with `fetch` on `/readyz` | db is healthy |
| worker | — | redis and db are healthy |

The images are slim and have no `curl`, so vote and result use the language already in the image. `/readyz` answers 200 only when the app reaches its dependency (Redis for vote, PostgreSQL for result), so `healthy` means the service can actually work.

result sets `HOSTNAME=0.0.0.0`: the Next.js standalone server listens on `$HOSTNAME`, which Docker sets to the container ID, so without it the server does not answer on `localhost` and the healthcheck fails.

`docker compose ps` after `docker compose up -d --build` from a clean state:

```
NAME                STATUS                    PORTS
exercise-db-1       Up 10 seconds (healthy)   5432/tcp
exercise-redis-1    Up 10 seconds (healthy)   6379/tcp
exercise-result-1   Up 5 seconds (healthy)    0.0.0.0:5001->8080/tcp, [::]:5001->8080/tcp
exercise-vote-1     Up 5 seconds (healthy)    0.0.0.0:5002->8080/tcp, [::]:5002->8080/tcp
exercise-worker-1   Up 5 seconds
```

A vote cast on vote appears on result:

```
$ curl -s http://localhost:5001/api/results
{"a":3,"b":1,"total":4}
```

## Task 4 — `--scale vote=3`

**The problem.** With `ports: "5000:8080"`, every vote container asks for host port 5000. Only one process can listen on a port, so the second container fails with `port is already allocated`.

**The solution.** vote publishes a range of host ports instead of one, and Compose gives each container the next free port in it:

```yaml
ports:
  - "5002-5004:8080"
```

The range starts at 5002 because 5001 is result's port: a range like 5000-5002 would make the second vote container and result fight over 5001. It also stays clear of 5000, which the AirPlay Receiver holds on macOS. The range has three ports, so it allows up to three vote containers; for more, widen it.

**How to reach vote and result.**

| Service | URL |
|---------|-----|
| vote-1 | http://localhost:5002 |
| vote-2 | http://localhost:5003 |
| vote-3 | http://localhost:5004 |
| result | http://localhost:5001 |

`docker compose ps` shows which port each container got.

`docker compose ps` after `docker compose up -d --scale vote=3`:

```
NAME                STATUS                    PORTS
exercise-db-1       Up 16 seconds (healthy)   5432/tcp
exercise-redis-1    Up 16 seconds (healthy)   6379/tcp
exercise-result-1   Up 11 seconds (healthy)   0.0.0.0:5001->8080/tcp, [::]:5001->8080/tcp
exercise-vote-1     Up 11 seconds (healthy)   0.0.0.0:5002->8080/tcp, [::]:5002->8080/tcp
exercise-vote-2     Up 5 seconds (healthy)    0.0.0.0:5003->8080/tcp, [::]:5003->8080/tcp
exercise-vote-3     Up 5 seconds (healthy)    0.0.0.0:5004->8080/tcp, [::]:5004->8080/tcp
exercise-worker-1   Up 10 seconds
```

**Different containers answer.** Each port reaches a different container, shown by the container ID at the bottom of the page:

```
$ for p in 5002 5003 5004; do curl -s http://localhost:$p/ | grep -o 'container ID [0-9a-f]*'; done
container ID 418b9e15b85e
container ID 77ac9c55446b
container ID 369c2bd6894c
```

Inside the Compose network, the name `vote` resolves to all three containers, and Docker's DNS spreads the requests across them. Twelve requests to `http://vote:8080/` from a container on the same network:

```
$ docker run --rm --network exercise_default curlimages/curl:8.23.0 \
    sh -c 'for i in $(seq 1 12); do curl -s http://vote:8080/ | grep -o "container ID [0-9a-f]*"; done' | sort | uniq -c
   4 container ID 369c2bd6894c
   3 container ID 418b9e15b85e
   5 container ID 77ac9c55446b
```

All three containers write to the same Redis, so a vote counts the same whichever one answers it.

## AI usage

I used Claude Code (Anthropic).

- **What it did:** it reviewed and corrected my `compose.yaml` in tasks 1 and 2, added the healthchecks and the start order of task 3, and wrote this README.
- **What I did:** I wrote the first version of `compose.yaml`, with the five services, and moved the credentials to `.env`, asking it to check each step.
- **What I changed:** I asked for corrections until the result followed the tasks of the brief.
