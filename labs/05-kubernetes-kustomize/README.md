# Lab 05: Kubernetes with Kustomize

MongoDB and Mongo Express on Kubernetes, rebuilt from my 2022 practice manifests with the things production clusters expect: a StatefulSet with its own volume, probes, resource limits, non-root pods, a network policy, generated secrets and separate dev and prod configuration without copy-paste.

## The idea in one minute

Kubernetes YAML for dev and prod is 90% the same. Copying it means fixing every bug twice. **Kustomize** (built into `kubectl`) keeps one **base** and small **overlays** that patch only what differs: replicas, sizes, image tags, an ingress. No templating language; the output is plain YAML.

```
base/                 shared manifests
overlays/dev/         + NodePort for local clusters
overlays/prod/        + pinned image, bigger volume and limits, Ingress with TLS, PodDisruptionBudget
```

## What's in here

| Concept | Where | Why it matters |
|---------|-------|----------------|
| StatefulSet + headless Service | `mongodb-statefulset.yaml` | Stable pod name (`mongodb-0`) and a volume that follows the pod |
| Readiness vs liveness probes | MongoDB container | Traffic waits until the DB answers; a hung process is restarted |
| Requests and limits | every container | The scheduler can place pods; one pod can't starve a node |
| Security context | every pod | Non-root, no privilege escalation, all Linux capabilities dropped, seccomp |
| Pod Security Admission | `namespace.yaml` | The namespace rejects pods that break the `restricted` profile |
| NetworkPolicy | `networkpolicy.yaml` | Only Mongo Express may reach MongoDB |
| secretGenerator | `base/kustomization.yaml` | Secrets come from a git-ignored file; a hash suffix restarts pods when they change |
| Overlays and patches | `overlays/` | Environment differences are explicit and reviewable |
| PodDisruptionBudget | `overlays/prod/pdb.yaml` | Node drains don't take the database down |

## Try it

```bash
cp base/credentials.env.example base/credentials.env     # set a password
kubectl kustomize overlays/dev                            # see the rendered YAML
kubectl apply -k overlays/dev
kubectl -n mongo-lab get pods,svc,pvc
kubectl -n mongo-lab port-forward svc/mongo-express 8081:8081
```

Validate without a cluster (this is what CI runs):

```bash
kustomize build overlays/prod | kubeconform -strict -summary
```

## Things I learned

- My 2022 version committed base64 "secrets". Base64 is encoding, not encryption; generated secrets from a git-ignored file (or External Secrets / Sealed Secrets in real clusters) keep them out of Git.
- A Deployment with a PVC works until you scale to two replicas and both pods fight over one volume. StatefulSets exist for that.
- `kubectl diff -k overlays/prod` before `apply` shows exactly what will change, like `terraform plan`.
