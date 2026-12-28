# Lab 09: Shift-left security pipeline (DevSecOps)

Security checks that run on every pull request, the same way tests do, so problems are found in minutes by the developer who wrote them, not months later in an audit. The pipeline is [`.github/workflows/security.yml`](../../.github/workflows/security.yml).

## The idea in one minute

**Shift left** means moving security earlier in the timeline. A leaked key caught before merge costs a minute; caught after it is public, it costs a key rotation and an incident report. DevSecOps treats each kind of risk with its own automated scanner:

| Risk | Scanner type | Tool here | Example finding |
|------|--------------|-----------|-----------------|
| Passwords and API keys in code | Secret scanning | gitleaks (whole history) | an AWS key in a config file |
| Flaws in our own code | SAST (static analysis) | Semgrep, CodeQL | user input passed to `exec()` |
| Known-vulnerable libraries | SCA (dependency scanning) | Trivy, Dependency Review | a library version with a published CVE |
| Insecure infrastructure code | IaC scanning | Checkov, Trivy misconfig | a privileged pod, a public S3 bucket |
| Problems only visible when running | DAST (dynamic testing) | OWASP ZAP baseline | missing security headers |
| Vulnerable OS packages in images | Image scanning | Trivy (lab 04) | an outdated OpenSSL in the base image |

All results are uploaded as **SARIF**, so they appear in the repository's Security tab and as comments on the pull request line that caused them.

## See the scanners catch real problems

`insecure-examples/` holds three deliberately bad files (they are excluded from the real pipeline):

- `Dockerfile`: `latest` tag, password in `ENV`, `chmod 777`, `ADD` from a URL, runs as root.
- `pod.yaml`: privileged, host network and PID, Docker socket mounted.
- `server.js`: command injection and SQL injection.

```bash
./scan-examples.sh
```

hadolint flags 6 issues in the Dockerfile and Checkov fails 23 checks across the Dockerfile and pod.

## Design choices

| Choice | Why |
|--------|-----|
| Weekly scheduled run | New CVEs are published for code that hasn't changed |
| `fetch-depth: 0` for gitleaks | A secret deleted in a later commit is still in history |
| Dependency review fails on HIGH and blocks GPL-3.0/AGPL-3.0 | Catches risky upgrades and licence problems at the pull request |
| Checkov starts with `soft_fail` | Introduce a scanner as reporting-only, fix the baseline, then make it blocking; teams ignore tools that fail every build on day one |
| ZAP runs against the real container | Some issues (headers, error pages) only exist at runtime |
| Narrow `permissions` per job | Only jobs that upload results get `security-events: write` |
| Actions pinned to commit SHAs | A tag can be moved to malicious code by whoever controls the action; a SHA can't |
| Dependency review needs the dependency graph | Turn it on in Settings → Code security, or the check can't run |

## Things I learned

- The pipeline's first run failed on this repo itself: Semgrep flagged every action pinned to a movable tag (`@v4`) and a Dependabot config with no cooldown. Every action is now pinned to a full commit SHA with the version in a comment, and Dependabot waits 7 days before proposing a new release.
- Scanners produce noise. A rules file (`zap-rules.tsv`) and allowlists (`.gitleaks.toml`) with a reason for each entry keep the signal useful.
- Secrets in Git history need rotating, not just deleting; scanning the full history finds the ones already exposed.
- The most effective fix for image vulnerabilities was lab 02's distroless base: fewer packages means fewer CVEs to triage.
