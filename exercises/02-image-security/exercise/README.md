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

