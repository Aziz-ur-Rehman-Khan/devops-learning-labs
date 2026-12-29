# Lab 08: Release automation

Version numbers, changelogs, image publishing and promotion to production, with no hand-edited version files and no unreviewed deploys.

> Builds on lab 04 (reusable image workflow) and lab 07 (GitOps). Merge those first.

## The idea in one minute

**Semantic versioning** (`MAJOR.MINOR.PATCH`) tells users what a release means: `fix` bumps the patch, `feat` bumps the minor, a breaking change (`feat!:`) bumps the major. Because this repo uses Conventional Commits, a tool can read the history and work the version out.

**Continuous delivery** means every release can go to production at any time; a person decides *when*. Environments with required reviewers are that decision point.

```
merge PRs to main ──► release-please keeps a "Release v1.4.0" PR updated (version + CHANGELOG)
                          │ merge it
                          ▼
                   tag v1.4.0 + GitHub release
                          │
                          ▼
     build & push ghcr.io/.../02-go-multistage-api:1.4.0  (scanned, multi-arch)
                          │
                          ▼
                   staging (automatic)
                          │  required reviewer approves
                          ▼
     production: opens a GitOps PR bumping the Rollout image → merge → canary (lab 07)
```

## What's in here

| File | What it shows |
|------|---------------|
| `.github/workflows/release-please.yml` | Release PR with the next version and changelog, generated from commit messages |
| `release-please-config.json` | Which commit types appear in which changelog section |
| `.github/workflows/release.yml` | Release-triggered pipeline: versioned image, staging, approval gate, production |
| GitHub environments | `staging` and `production`, with required reviewers and deployment history in the UI |

## Try it

1. In **Settings → Environments**, create `staging` and `production`; add yourself as a required reviewer on `production`.
2. Merge a `feat:` pull request. release-please opens or updates a release PR.
3. Merge the release PR. Watch **Actions → Release** build the image, deploy staging and wait for your approval.
4. Approve. A pull request appears that bumps the production Rollout; merging it starts the canary.

## Things I learned

- Versions derived from commits removed the "who bumps the version?" argument entirely.
- The approval gate belongs on the **environment**, not in the workflow file, so it can't be edited away in a pull request.
- Production changes still arrive as a pull request, so even an approved release leaves a reviewable diff and a one-click revert.
