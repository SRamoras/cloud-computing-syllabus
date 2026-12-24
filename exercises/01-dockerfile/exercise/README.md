# Exercise 01 — Images and the Dockerfile

`vote/`, `result/` and `worker/` each have their `Dockerfile` and `.dockerignore`.

## Build

From the root of the repository:

```bash
cd exercises/01-dockerfile/exercise
docker build -t ex01-vote:1.0 --build-arg APP_VERSION=1.0 ./vote
docker build -t ex01-result:1.0 ./result
docker build -t ex01-worker:1.0 ./worker
```

## Task 5 — Measures

| Measure | Value |
|---------|-------|
| worker image size, single stage (build with the build stage only) | 755 MB (145 MB compressed) |
| worker image size, multi-stage | 24.5 MB (7.88 MB compressed) |
| vote rebuild time after changing `vote/main.py`, code copied before the install | 1m 17.9s (≈ 78 s) |
| vote rebuild time after changing `vote/main.py`, code copied after the install | 0.52 s |

## Task 6 — vote with version 1.0

```
$ docker run -d --rm --name ex01-vote-test -p 8085:8080 ex01-vote:1.0

$ curl -s localhost:8085 | grep Version
        <div id="hostname">Version 1.0, processed by container ID 9c20cb98d657</div>

$ docker stop ex01-vote-test
```

`ex6.png` is a screenshot of the same page in the browser.

## AI usage

I wrote the Dockerfiles and the `.dockerignore` files, and measured the values of task 5, without AI. Later I used Claude Code (Anthropic) to write this README and to check that the build commands work.
