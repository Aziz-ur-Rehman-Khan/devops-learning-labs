# Lab 01: Docker fundamentals with a Node.js API

A notes API on Express and MongoDB, containerised the way you'd run it in production, then wired to its database with Docker Compose.

## The idea in one minute

A container image is a stack of read-only **layers**. Docker reuses a layer from cache until the files that built it change. So the order of instructions decides how fast builds are: copy `package.json` and install dependencies first, copy source code last. Then a one-line code change rebuilds in seconds instead of reinstalling every package.

Compose describes several containers, their network, volumes and start order in one file, so the whole stack starts with one command.

## What's in here

| Concept | Where | Why it matters |
|---------|-------|----------------|
| Layer caching | `Dockerfile`, deps stage | Dependencies reinstall only when `package-lock.json` changes |
| BuildKit cache mount | `RUN --mount=type=cache` | npm's download cache survives between builds without bloating the image |
| `.dockerignore` | `.dockerignore` | Keeps `node_modules`, tests and `.env` out of the build context |
| Multiple targets | `dev` and `runtime` stages | One Dockerfile for live-reload development and for production |
| Non-root user | `USER 1000:1000` | A compromised process can't write to system paths |
| Smaller attack surface | removes npm and yarn from runtime | The app never needs them in production |
| Health check without curl | `healthcheck.js` | Alpine images don't ship curl; Node can probe itself |
| Liveness vs readiness | `/healthz`, `/readyz` | "Process is up" is different from "can reach the database" |
| Graceful shutdown | `server.js` SIGTERM handler | Deploys don't cut off in-flight requests |
| `init: true` | `compose.yaml` | Tini forwards signals to Node and reaps zombie processes |
| `depends_on: service_healthy` | `compose.yaml` | The API waits for MongoDB to accept connections, not just to start |
| Hardening | `read_only`, `no-new-privileges`, resource limits | Limits damage and noisy-neighbour effects |
| Profiles | `mongo-express` in the `debug` profile | Admin tools only start when asked for, and only on localhost |
| Compose watch | `develop.watch` | `docker compose watch` syncs code into the container on save |

## Try it

```bash
cp .env.example .env                        # then change the passwords
docker compose up --build -d --wait         # --wait returns once everything is healthy
curl -X POST localhost:3000/notes -H 'content-type: application/json' -d '{"text":"hello"}'
curl localhost:3000/notes

docker compose --profile debug up -d        # adds Mongo Express on http://127.0.0.1:8081
docker compose watch                        # live reload while you edit src/
docker compose down -v                      # stop and delete the data volume
```

Run the tests without Docker or a database (the app takes its database as a parameter, so tests pass in a fake):

```bash
npm ci && npm test
```

## Things I learned

- `depends_on` alone only waits for the container to **start**. Without a health check condition the API crashes on its first connection attempt.
- Node as PID 1 ignores SIGTERM by default, so `docker stop` waits 10 seconds and then kills it. `init: true` or handling the signal fixes that.
- Secrets belong in a git-ignored `.env`; the repo ships only `.env.example`.
