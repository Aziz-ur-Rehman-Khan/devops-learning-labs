# Lab 03: Jenkins as code

A Jenkins controller that can be destroyed and rebuilt identically in minutes: plugins pinned in a file, every setting in YAML, jobs defined in code, and a declarative pipeline that tests, builds and smoke-tests the Go API from lab 02.

## The idea in one minute

A Jenkins server configured by clicking through the UI is a **snowflake**: nobody knows exactly how it was set up, and if the disk dies the setup dies with it. "As code" means the server is described by files in Git:

- `plugins.txt` says which plugins to install.
- `casc.yaml` (Configuration as Code) holds users, permissions and settings.
- Job DSL inside `casc.yaml` creates the pipeline job.
- `Jenkinsfile` describes the pipeline itself.

Rebuild the container and you get the same Jenkins every time. Every change is reviewed in a pull request.

## What's in here

| File | What it shows |
|------|---------------|
| `Dockerfile` | Official LTS image pinned to a version, plugins baked in at build time, setup wizard disabled, non-root, health check |
| `plugins.txt` | One reviewed list of plugins |
| `casc.yaml` | Local users from environment variables (no passwords in Git), matrix permissions, CSRF protection, a seeded pipeline job |
| `compose.yaml` | Jenkins plus Docker-in-Docker over TLS, so pipelines build images without mounting the host's Docker socket |
| `Jenkinsfile` | Declarative stages, containerised test agent, timeouts, no concurrent builds, build retention, a smoke test on the health check, a manual approval gate on `main`, and cleanup in `post` |

## Try it

```bash
cp .env.example .env               # set a real password
docker compose up --build -d
open http://localhost:8080         # log in with the values from .env; the go-api job already exists
docker compose down                # the jenkins-home volume keeps build history
```

## Things I learned

- Mounting `/var/run/docker.sock` into Jenkins gives every pipeline root on the host. Docker-in-Docker with TLS keeps builds isolated.
- `input` steps should sit outside an agent block in production pipelines so they don't hold an executor while waiting for a human.
- Pinning the Jenkins version and plugins turned "Jenkins broke after an update" into a pull request I can review and roll back.
