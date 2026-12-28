# DevOps Learning Labs

Hands-on labs that take common DevOps tools from "it runs on my machine" to production-style practice: small images, non-root containers, health checks, CI on every pull request, and declarative Kubernetes deployments.

Each lab is self-contained, has its own README with the problem it solves, how to run it, and what I learned.

## Labs

Every lab README starts with **The idea in one minute** (the concept in plain words, why teams use it, what goes wrong without it) and ends with **Things I learned**.

### Track 1: Foundations

| # | Lab | What it shows |
|---|-----|---------------|
| 01 | [Docker fundamentals with a Node.js API](labs/01-docker-node-api) | Layer caching, `.dockerignore`, non-root user, health checks, Compose dependencies, profiles and watch |
| 02 | [Multi-stage Go API](labs/02-go-multistage-api) | Static binary on distroless (~15 MB), multi-arch builds, tests, graceful shutdown |
| 03 | [Jenkins as code](labs/03-jenkins-as-code) | Reproducible Jenkins: pinned plugins, Configuration as Code, declarative pipeline |

### Track 2: Continuous integration

| # | Lab | What it shows |
|---|-----|---------------|
| 04 | [GitHub Actions CI](labs/04-github-actions-ci) | Stages and fast feedback, path filters, matrix builds, dependency and layer caching, reusable workflows, required checks |

### Track 3: Continuous delivery

| # | Lab | What it shows |
|---|-----|---------------|
| 05 | [Kubernetes with Kustomize](labs/05-kubernetes-kustomize) | StatefulSet, probes, limits, security context, generated secrets, dev/prod overlays |
| 06 | [Helm chart for the Go API](labs/06-helm-go-api) | Templated chart with values schema, HPA, PDB and `helm test` |
| 07 | [GitOps and canary releases](labs/07-gitops-argocd) | Argo CD syncing from Git, Argo Rollouts canary with automatic rollback |
| 08 | [Release automation](labs/08-release-automation) | Semantic versions from commits, changelog, image publishing, environments with approval |

### Track 4: DevSecOps

| # | Lab | What it shows |
|---|-----|---------------|
| 09 | [Shift-left security pipeline](labs/09-devsecops-pipeline) | Secret scanning, SAST, dependency and image scanning, IaC scanning, DAST with OWASP ZAP |
| 10 | [Software supply chain](labs/10-supply-chain-security) | SBOMs, keyless signing with Cosign, build provenance, Kyverno blocking unsigned images |

### Track 5: Platform

| # | Lab | What it shows |
|---|-----|---------------|
| 11 | [Observability with OpenTelemetry](labs/11-observability-otel) | Metrics and traces from the Go API, Prometheus, Grafana dashboards as code |
| 12 | [Terraform module with tests](labs/12-terraform-module-testing) | Reusable AWS module, `terraform test`, tflint, Checkov |

### Track 6: Linux and servers

| # | Lab | What it shows |
|---|-----|---------------|
| 13 | [VM bootstrap with cloud-init user data](labs/13-cloud-init-user-data) | A fresh VM hardened and serving the API on first boot: users, SSH, automatic updates, fail2ban |
| 14 | [systemd services and timers](labs/14-systemd-services) | Hardened unit files, restart policies, sandboxing, journald, timers in place of cron |
| 15 | [Linux firewall with iptables and nftables](labs/15-linux-firewall) | Default-deny rules, connection tracking, rate limiting, persistence, automated rule tests |
| 16 | [Nginx WAF with ModSecurity and OWASP CRS](labs/16-nginx-waf-modsecurity) | Reverse proxy, security headers, rate limits, a WAF that blocks SQL injection and XSS |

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
