# Exercise 02 — Image security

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

## Task 5 — Trivy version and scan date

_TODO_
