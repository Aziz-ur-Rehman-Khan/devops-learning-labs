# Lab 07: GitOps with Argo CD and canary releases

The cluster's desired state lives in this repository. Argo CD watches `main` and makes the cluster match it. Argo Rollouts turns an image change into a gradual canary release that rolls itself back if health checks fail.

## The idea in one minute

**Push-based CD** (a pipeline runs `kubectl apply`) needs cluster credentials in CI, and nobody can tell whether the cluster still matches Git after someone runs a manual command.

**GitOps** flips it: an agent inside the cluster **pulls** from Git and continuously reconciles.

- Deploy = merge a pull request. Rollback = `git revert`.
- Manual changes are detected as drift and undone (`selfHeal`).
- CI never holds cluster credentials.

**Canary releases** send a small share of traffic to the new version first and only continue if it stays healthy.

```
 git merge ──► GitHub ◄── pulls ── Argo CD ──► books-dev   (Helm chart from lab 06)
                                      └──────► books-prod  (Rollout: 20% → analysis → 50% → 100%)
```

## What's in here

| File | What it shows |
|------|---------------|
| `bootstrap.sh` | kind cluster with three nodes, Argo CD and Argo Rollouts at pinned versions, then one `kubectl apply` and never again |
| `argocd/root-app.yaml` | App of apps: one Application manages all the others |
| `argocd/apps/go-api-dev.yaml` | Argo CD rendering the lab 06 Helm chart with inline values, auto-sync, prune, self-heal and retries |
| `argocd/apps/go-api-canary.yaml` | The prod app, pointing at the Rollout |
| `rollouts/rollout.yaml` | Canary steps with stable and canary services |
| `rollouts/analysis-template.yaml` | Automated analysis: repeated health probes; two failures abort and roll back |

## Try it

```bash
./bootstrap.sh
kubectl argo rollouts get rollout go-api -n books-prod --watch
```

Then change the image tag in `rollouts/rollout.yaml`, merge to `main`, and watch the canary progress. Point it at a tag that doesn't exist and watch the analysis fail and the rollout abort.

Prove self-heal: `kubectl -n books-dev scale deploy go-api-dev-go-api --replicas=5`. Argo CD puts it back to 1 within seconds.

## Things I learned

- Auto-sync without `prune` leaves deleted resources running forever; without `selfHeal`, Git and the cluster quietly drift apart.
- The canary analysis is the part that matters. Real setups query Prometheus for error rate and latency instead of a simple probe.
- Image tag updates can be automated too (Argo CD Image Updater or a CI job that opens a pull request), so even releases go through review.
