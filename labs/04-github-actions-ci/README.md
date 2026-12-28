# Lab 04: Continuous integration with GitHub Actions

This repository's own pipeline is the lab. Every pull request is linted, tested, built and scanned before it can be merged. The workflows live in [`.github/workflows`](../../.github/workflows).

## The idea in one minute

**Continuous integration** means everyone merges small changes into `main` often, and a machine checks every change automatically. The goal is fast, trustworthy feedback: a developer should know within minutes whether their change broke something, long before it reaches users.

A good pipeline is:

1. **Fast:** cheap checks first, caching everywhere, only test what changed.
2. **Reliable:** the same result every run; no "just re-run it".
3. **Required:** branch protection blocks merging until it is green.

## How this pipeline is built

```
pull request
   │
   ├─ changes ──────► which labs changed? (path filter) + image matrix
   ├─ pr-title ─────► Conventional Commits title
   ├─ lint ─────────► hadolint, actionlint, shellcheck
   │
   ├─ node (22, 24) ► npm ci + tests           only if lab 01 changed
   ├─ go ───────────► gofmt, vet, race tests   only if lab 02 changed
   ├─ kubernetes ───► kustomize + kubeconform  only if lab 05 changed
   ├─ helm ─────────► lint + kubeconform       only if lab 06 changed
   ├─ terraform ────► fmt, validate, tflint, terraform test
   ├─ linux ────────► each Linux lab's test.sh
   │
   └─ images (matrix, reusable workflow)
         buildx with GitHub Actions layer cache → Trivy scan → push to GHCR (main only, amd64 + arm64)
```

| Concept | Where | Why it matters |
|---------|-------|----------------|
| Path filters | `changes` job | A docs change doesn't run the Go tests; pipelines stay fast as the repo grows |
| Dynamic matrix | image list built with `find` + `jq` | A new lab with a Dockerfile is built automatically, no workflow edit |
| Static matrix | Node 22 and 24 | Proves the app works on the current and next LTS |
| Dependency caching | `setup-node` / `setup-go` cache | Skips re-downloading packages on every run |
| Docker layer caching | `cache-from: type=gha` | Unchanged layers are reused between runs |
| Reusable workflow | `reusable-docker-build.yml` | One definition of "how we build images", called by every lab |
| Concurrency | `cancel-in-progress` | A new push cancels the outdated run and saves minutes |
| Least privilege | `permissions: contents: read` | A compromised step can't push code or publish packages |
| Job summary | `$GITHUB_STEP_SUMMARY` | Coverage and image size show on the run page |
| Required checks | branch protection on `main` | Nobody, including admins, merges a red build |

## Try it

Open a pull request that changes one lab and watch only the relevant jobs run. To run the same checks locally:

```bash
make lint
make test
make validate
```

Lint workflow files before pushing: `docker run --rm -v "$PWD:/repo" -w /repo rhysd/actionlint`.

## Things I learned

- Putting `needs: changes` and an `if:` on each job gave the biggest speed-up; most pull requests touch one lab.
- Pushing images only from `main` means pull requests from forks never get registry credentials.
- A reusable workflow cut the image build from five copies to one, so a fix (like adding a scan) lands everywhere at once.
