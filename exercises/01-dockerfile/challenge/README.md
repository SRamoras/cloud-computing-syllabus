# Challenge 01 — How small can the vote image get

| File | Final image |
|---|---|
| `vote/Dockerfile.slim` | `python:3.14-slim` |
| `vote/Dockerfile.alpine` | `python:3.14-alpine` |
| `vote/Dockerfile.distroless` | multi-stage: virtual environment built on `debian:trixie-slim`, copied to `gcr.io/distroless/python3-debian13` |

## Build and run

From the root of the repository:

```bash
cd exercises/01-dockerfile/challenge/vote
for v in slim alpine distroless; do
  docker build --no-cache --build-arg APP_VERSION=1.0 -f Dockerfile.$v -t ch01-vote:$v .
done
docker images ch01-vote
docker run -d --rm --name ch01-distroless -p 8093:8080 ch01-vote:distroless
curl -s localhost:8093 | grep Version
docker exec -it ch01-distroless sh
docker stop ch01-distroless
```

## Results

| | slim | alpine | distroless |
|---|---|---|---|
| Size on disk | 258 MB | 131 MB | 139 MB |
| Compressed size (what is pulled) | 56.1 MB | 30.6 MB | 30.5 MB |
| Clean build, first / second run | 15.3 s / 10.1 s | 10.3 s / 9.7 s | 23.4 s / 23.9 s |
| `docker exec -it <container> sh` | works | works | fails |
| Python | 3.14 | 3.14 | 3.13 |
| Fixable HIGH / CRITICAL (Trivy 0.77.0, 2026-12-24) | 1 / 0 | 5 / 0 | 0 / 0 |

Measured on an Apple Silicon Mac (arm64). The base images were already pulled, so the times leave out that download, but they include the packages from PyPI and, for distroless, from Debian.

All three answer with `Version 1.0`. This is the shell in distroless:

```
$ docker exec ch01-distroless sh -c 'echo shell ok; id'
OCI runtime exec failed: exec failed: unable to start container process: exec: "sh": executable file not found in $PATH
```

## Two details of the distroless build

- **The build stage is Debian 13, not `python:3.14`.** `pydantic-core` is compiled for one Python version, and distroless has the Python of Debian 13, which is 3.13. Debian also has it in the same place (`/usr/bin/python3`), so the link inside the virtual environment still works after the copy.
- **`ENTRYPOINT` is replaced.** The one in the base image is its own Python, which does not see the packages in `/venv`.

## Which one I would use in production

**Distroless.** It is as small to pull as alpine, and it has no shell, no package manager and no `pip`, so someone who breaks into the app finds fewer tools, and there are fewer packages to patch. It was the only one without fixable HIGH vulnerabilities on the day of the scan.

What it costs:

- No `sh` for debugging. In Kubernetes, `kubectl debug` adds a temporary container with tools to the running Pod.
- The Python version is the one Debian ships. To use 3.14, I would choose slim.
- The build is slower and the Dockerfile has more to understand.
- The tag has no version, so in production I would pin it by digest.

**Alpine** is the smallest on disk, but it uses musl instead of glibc. This app works because all its dependencies publish musl wheels; one that does not would have to be compiled, with a compiler in the build. **Slim** is the largest, but the simplest and most compatible: a good choice when the team needs a shell in the container or a recent Python.

## AI usage

I used Claude Code (Anthropic). It did this challenge: it wrote the three Dockerfiles, ran the builds and the measurements, and wrote this README. I have not changed what it wrote.
