# Branching strategy

This repository uses **GitHub Flow**, a trunk-based model suited to continuous delivery.

```
main ──●──────────●──────────●──────────●──▶  (protected, always releasable)
        \        /  \        /  \        /
         feat/...    ci/...     fix/...
```

## Rules

| Rule | Why |
|------|-----|
| `main` is protected: no direct pushes, 1 approval, required status checks | Nothing reaches `main` without review and green CI |
| Branches are short-lived and named `<type>/<short-description>` | Small changes are easier to review and roll back |
| Pull request titles follow Conventional Commits | Titles become squash-commit messages and drive the changelog |
| Squash merge, then delete the branch | One commit per change keeps history readable and `git revert` simple |
| Releases are tags (`vX.Y.Z`) created by release-please | Version numbers come from commit types: `fix` = patch, `feat` = minor, `!` = major |

## Why not Git Flow?

Git Flow (`develop`, `release/*`, `hotfix/*`) fits products with scheduled releases and several supported versions. For a continuously delivered service it adds long-lived branches and merge overhead without benefit. I have used both; in my experience trunk-based flow with strong CI catches integration problems earlier.

## Hotfixes

A hotfix is just a `fix/` branch from `main` with a fast review. Because `main` is always releasable, there is no separate hotfix line to maintain.
