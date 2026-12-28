# DevOps Learning Labs

Hands-on labs that take common DevOps tools from "it runs on my machine" to production-style practice: small images, non-root containers, health checks, CI on every pull request, and declarative Kubernetes deployments.

Each lab is self-contained, has its own README with the problem it solves, how to run it, and what I learned.

## Labs

| # | Lab | Tools | What it shows |
|---|-----|-------|---------------|
| 01 | [Docker fundamentals with a Node.js API](labs/01-docker-node-api) | Docker, Compose, MongoDB | Layer caching, `.dockerignore`, non-root user, health checks, Compose dependencies and profiles |
| 02 | [Multi-stage Go API](labs/02-go-multistage-api) | Go, Docker | Static binary on a distroless image (~10 MB), unit tests, graceful shutdown |
| 03 | [Jenkins as code](labs/03-jenkins-as-code) | Jenkins, JCasC, Docker | Reproducible Jenkins controller: pinned plugins, configuration as code, declarative pipeline |
| 04 | [Kubernetes with Kustomize](labs/04-kubernetes-kustomize) | Kubernetes, Kustomize | MongoDB StatefulSet + Mongo Express, generated secrets, probes, limits, dev/prod overlays |
| 05 | [Helm chart for the Go API](labs/05-helm-go-api) | Helm | Templated chart with values schema, HPA, PDB, security context and `helm test` |
| 06 | [Supply-chain security](labs/06-supply-chain-security) | BuildKit, Syft, Trivy, Cosign | SBOMs, vulnerability gates, keyless image signing and build provenance |
| 07 | [Observability with OpenTelemetry](labs/07-observability-otel) | OpenTelemetry, Prometheus, Grafana | Metrics and traces from the Go API, dashboards as code |
| 08 | [GitOps with Argo CD](labs/08-gitops-argocd) | Argo CD, kind, Helm | Git as the source of truth: a commit to `main` changes the cluster |
| 09 | [Terraform module with tests](labs/09-terraform-module-testing) | Terraform / OpenTofu, tflint, Checkov | A reusable AWS module with `terraform test`, linting and policy-as-code scans |

Every lab README starts with **The idea in one minute**: the concept in plain words, why teams use it, and what goes wrong without it.

## Developer experience

- **Dev container** (`.devcontainer/`): open the repo in VS Code or GitHub Codespaces and every tool is already installed.
- **pre-commit hooks**: formatting, YAML checks, hadolint and secret scanning run before each commit.
- **Compose watch**: `docker compose watch` in lab 01 syncs code changes into the running container.

## How this repo is run

- **Branching:** GitHub Flow. `main` is always deployable and protected; every change lands through a short-lived branch and a pull request. See [docs/branching-strategy.md](docs/branching-strategy.md).
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org) (`feat:`, `fix:`, `ci:`, `docs:` ...). Pull request titles are checked in CI.
- **CI:** every pull request lints Dockerfiles, runs unit tests, builds images, scans them for vulnerabilities and validates Kubernetes and Helm manifests. See [.github/workflows/ci.yml](.github/workflows/ci.yml).
- **Releases:** merges to `main` feed an automated changelog and semantic version tags; tagged builds push images to GitHub Container Registry.

## Quick start

```bash
make help          # list all targets
make lab01-up      # run the Node API + MongoDB with Docker Compose
make lab02-test    # run the Go unit tests
make lint          # hadolint every Dockerfile
```

## Background

These labs grew out of my 2022 Docker, Kubernetes, Helm and Jenkins practice repos. I rebuilt them here with what I now use day to day as a DevOps engineer.
