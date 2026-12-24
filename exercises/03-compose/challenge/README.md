# Challenge 03 — nginx in front of the scaled vote

| File | What it is |
|---|---|
| `compose.yaml` | The app of exercise 03 plus `nginx`, the only service that publishes a port (8080). |
| `nginx.conf` | Forwards to `vote:8080`. Used by default. |
| `nginx.resolve.conf` | The same, but it notices when vote is scaled. |
| `vote/`, `result/`, `worker/`, `.env.example` | Copied from exercise 03. |

## Run it

From the root of the repository:

```bash
(cd app/seed && scripts/setup.sh)      # once, for the load generator
cd exercises/03-compose/challenge
cp .env.example .env
docker compose up -d --build --scale vote=3 --wait

(cd ../../../app/seed && .venv/bin/python -m seed votes --url http://localhost:8080/)

# Votes answered by each container
docker compose logs vote --no-color | grep '"POST / ' | cut -d'|' -f1 | sort | uniq -c
```

The page is at http://localhost:8080. result publishes no port, so its totals are read from inside:

```bash
docker compose exec result node -e "fetch('http://127.0.0.1:8080/api/results').then(r => r.text()).then(console.log)"
```

`docker compose down -v` removes everything.

## Task 2 and 3 — How the load is spread

Each step sends 3000 votes (2000 for a, 1000 for b, 50 at a time). The numbers are the votes answered in that step:

| Step | vote-1 | vote-2 | vote-3 | vote-4 | vote-5 |
|---|---|---|---|---|---|
| 3 replicas | 995 | 999 | 1006 | | |
| Scaled to 5, nginx not touched | 1000 | 999 | 1001 | **0** | **0** |
| After `nginx -s reload` | 603 | 607 | 592 | 597 | 601 |

**With 3 replicas each one answers a third.** When a name has several addresses, nginx puts them all in one group and uses them in turn (round-robin). The counts are not exactly 1000 because each nginx worker process keeps its own turn.

Only `POST /` is counted, because the healthcheck also writes to the log, with `GET /readyz`.

## How nginx resolves `vote`

Docker's DNS server (127.0.0.11) returns one address per container:

```
$ docker compose exec nginx nslookup vote 127.0.0.11
Name:	vote
Address: 172.20.0.5
Name:	vote
Address: 172.20.0.4
Name:	vote
Address: 172.20.0.6
```

With `proxy_pass http://vote:8080`, nginx asks **once, when it starts**, and keeps the answer.

**From 3 to 5.** The DNS returns five addresses right away, but nginx keeps using the three it knows, so vote-4 and vote-5 are healthy and get nothing. `docker compose exec nginx nginx -s reload` makes it ask again.

The same happens in the other direction: after scaling down, nginx still knows the addresses of the removed containers.

## Without the reload

`nginx.resolve.conf` puts `vote` in an `upstream` with `server vote:8080 resolve;` and a `resolver` that points to Docker's DNS. nginx asks again every 5 seconds:

```bash
NGINX_CONF=nginx.resolve.conf docker compose up -d --scale vote=3 --wait
NGINX_CONF=nginx.resolve.conf docker compose up -d --no-recreate --scale vote=5 --wait
```

| Step | vote-1 | vote-2 | vote-3 | vote-4 | vote-5 |
|---|---|---|---|---|---|
| 3 replicas | 1159 | 681 | 1159 | | |
| Scaled to 5, no reload | 603 | 591 | 602 | 602 | 602 |

vote-4 and vote-5 now get their share without a reload.

**The first line is uneven because one vote failed** (`HTTP 502`), out of the 15 000 sent in all the steps. The nginx log shows why:

```
[error] recv() failed (104: Connection reset by peer) while reading response header from upstream, ... upstream: "http://172.20.0.5:8080/"
[warn] upstream server temporarily disabled while reading response header from upstream
```

After one failure nginx stops using a server for 10 seconds (`max_fails=1 fail_timeout=10s`, the defaults), so vote-2 missed part of the traffic. nginx did not try the vote on another container because repeating a `POST` could count it twice. I did not confirm why the connection was reset. The likely cause is that nginx reused an idle connection at the moment uvicorn closed it, which it does after 5 seconds.

## AI usage

I used Claude Code (Anthropic). It did this challenge: it wrote the nginx files, changed `compose.yaml`, ran the load tests and wrote this README. I have not changed what it wrote.
