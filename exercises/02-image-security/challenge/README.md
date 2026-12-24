# Challenge 02 — Scan the Dockerfile and the SBOM

| File | What it is |
|---|---|
| `vote/`, `result/`, `worker/` | The services of exercise 02. vote and result have a new `HEALTHCHECK`. |
| `result.sbom.json` | List of everything inside the result image, in CycloneDX format. |

Trivy 0.77.0, vulnerability database of 2026-12-23. Scans run on 2026-12-24.

## Commands

From the root of the repository:

```bash
cd exercises/02-image-security/challenge
for s in vote result worker; do trivy config $s; done

docker build -t ch02-result:1.0 ./result
trivy image --format cyclonedx --output result.sbom.json ch02-result:1.0

trivy image --severity CRITICAL,HIGH --ignore-unfixed ch02-result:1.0
trivy sbom --severity CRITICAL,HIGH --ignore-unfixed result.sbom.json
```

## Task 1 — `trivy config`

| Dockerfiles | vote | result | worker |
|---|---|---|---|
| Exercise 01 | 1 HIGH, 1 LOW | 1 HIGH, 1 LOW | 1 HIGH, 1 LOW |
| Exercise 02 | 1 LOW | 1 LOW | 1 LOW |
| This challenge | **0** | **0** | 1 LOW |

- **DS-0002 (HIGH), no `USER`: the image runs as root.** Exercise 02 had already fixed it with `USER 1000:1000`, so there was no finding of severity HIGH or above left to fix. The exercise 01 files show that the scan does find it.
- **DS-0026 (LOW), no `HEALTHCHECK`.** The task does not ask for it, but vote and result have one now. The images have no `curl`, so the check uses Python and Node, on `/healthz`. Both containers become `healthy`:

  ```
  $ docker ps --filter name=ch02- --format '{{.Names}} {{.Status}}'
  ch02-r Up 35 seconds (healthy)
  ch02-v Up 37 seconds (healthy)
  ```

- **DS-0026 does not apply to worker.** It is a single binary on `scratch`: no port to ask and no other program to run the check with. If the process stops, the container stops.

Kubernetes ignores `HEALTHCHECK` and uses its own probes. It is useful for Docker and Compose.

## Task 2 — SBOM and image scan compared

| | `trivy image` | `trivy sbom` |
|---|---|---|
| All vulnerabilities | 41 | 41 |
| HIGH / CRITICAL with a fix | 25 / 0 | 25 / 0 |
| Alpine packages | 3 | 3 |
| Node packages | 22 | 22 |
| Time (vulnerabilities only, no cache) | 10.0 s | 1.2 s |

The two lists are identical, one by one. The SBOM has 201 components: 200 packages and the operating system.

What differs is what they *can* find. The SBOM is only a list of names and versions, so it finds known vulnerabilities, but not a secret copied into a file, which `trivy image` also looks for.

The HIGH findings in Node packages are all in `npm`, which comes with the `node:24-alpine` base image. The app does not use it: it runs `node server.js`.

## Task 3 — When an SBOM is more useful

New vulnerabilities are published every day for images that have not changed. With the SBOM saved at build time, the same list can be checked again every day against the new database, in about a second, without pulling the image or having access to the registry. It also answers "which of our images contain this library?" with a search in files, and it can be given to a client or an auditor without giving them the image.

Scanning the image is better before publishing it: it sees what is really there, secrets included. An SBOM is only as good as the tool that made it, and it is only valid for that exact build.

## AI usage

I used Claude Code (Anthropic). It did this challenge: it ran the scans, added the `HEALTHCHECK` to vote and result, generated the SBOM and wrote this README. I have not changed what it wrote.
