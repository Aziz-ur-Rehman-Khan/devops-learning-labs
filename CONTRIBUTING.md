# Contributing

## Workflow

1. Branch from an up-to-date `main` using a prefix that matches the change:
   `feat/`, `fix/`, `ci/`, `docs/`, `chore/`, `refactor/`.
2. Keep the branch short-lived (hours to a few days) and focused on one change.
3. Write commits in Conventional Commits form, e.g. `feat(lab-02): add graceful shutdown`.
4. Open a pull request using the template. CI must pass before merge.
5. Squash-merge so `main` keeps one meaningful commit per change; delete the branch.

## Local checks

```bash
make lint     # hadolint
make test     # unit tests for all labs
make validate # compose, kustomize and helm validation
```
