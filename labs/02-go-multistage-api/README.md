# Lab 02: Multi-stage Go API

A small REST API for books, written with only the Go standard library, packaged into a ~15 MB image that has no shell and runs as a non-root user.

## The idea in one minute

A Docker image should contain what the app needs to **run**, not what it needed to **build**. A multi-stage Dockerfile builds in one image (with the compiler) and copies only the finished binary into a tiny runtime image.

| | Single stage (`golang:1.24-alpine`) | Multi-stage (`distroless/static`) |
|---|---|---|
| Image size | ~300 MB | ~15 MB |
| Shell / package manager | yes | none |
| Attack surface | compiler, apk, busybox | one static binary |

Without it you ship hundreds of megabytes of tools that attackers can use and scanners will flag.

## What's in here

| File | What it shows |
|------|---------------|
| `cmd/api/main.go` | Structured JSON logging (`log/slog`), graceful shutdown on SIGTERM, request timeouts, version injected at build time |
| `internal/books/` | Method-aware routing (Go 1.22+ `GET /books/{id}`), validation, a thread-safe store |
| `internal/books/handler_test.go` | Table-driven tests, `httptest`, and a concurrency test run with `-race` |
| `Dockerfile` | BuildKit cache mounts, multi-arch build args, distroless runtime, numeric non-root user, `HEALTHCHECK` without a shell |
| `.dockerignore` | Allow-list: only source files reach the build context |

## Try it

```bash
go test -race ./...
docker build -t labs/go-api:dev --build-arg VERSION=0.1.0 .
docker run --rm -p 8080:8080 labs/go-api:dev

curl -X POST localhost:8080/books -d '{"title":"Accelerate","author":"Nicole Forsgren"}'
curl localhost:8080/books
curl localhost:8080/version   # 0.1.0
```

Build for ARM (for example Apple Silicon or AWS Graviton) with the same Dockerfile:

```bash
docker buildx build --platform linux/amd64,linux/arm64 -t labs/go-api:multiarch .
```

## Things I learned

- Distroless images have no shell, so `HEALTHCHECK CMD curl ...` can't work. The binary probes itself with `-healthcheck` instead.
- `docker stop` sends SIGTERM and waits 10 seconds. Without graceful shutdown, in-flight requests are cut off on every deploy.
- Copying `go.mod` before the source means dependency downloads are cached and only re-run when dependencies change.
