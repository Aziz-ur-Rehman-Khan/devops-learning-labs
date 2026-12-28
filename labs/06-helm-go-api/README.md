# Lab 06: Helm chart for the Go API

A production-style Helm chart for the books API from lab 02: zero-downtime rolling updates, autoscaling, a disruption budget, a locked-down pod, a values schema that rejects bad input, and a built-in `helm test`.

## The idea in one minute

**Helm** is a package manager for Kubernetes. A chart is a set of templated manifests plus a `values.yaml` of settings. Teams install the same chart into every environment and change only the values. Helm also tracks **releases**, so `helm rollback` returns to the previous version in one command.

Kustomize (lab 05) patches YAML; Helm templates it. Helm suits apps you ship to many places or to other teams; Kustomize suits environment differences in one place. Many teams use both.

## What's in here

| Concept | Where | Why it matters |
|---------|-------|----------------|
| Values schema | `values.schema.json` | `helm install --set replicaCount=0` fails fast instead of deploying something broken |
| Zero-downtime rollout | `maxUnavailable: 0` | New pods must be ready before old ones stop |
| HPA | `templates/hpa.yaml` | Scales between 2 and 6 pods on CPU |
| PDB | `templates/pdb.yaml` | Node maintenance can't evict the last running pod |
| Topology spread | `deployment.yaml` | Replicas land on different nodes |
| Locked-down pod | `securityContext` | Non-root, read-only root filesystem, no capabilities, seccomp, no service account token |
| Helpers | `_helpers.tpl` | Consistent names and the standard `app.kubernetes.io/*` labels |
| Chart test | `templates/tests/` | `helm test` proves the release actually serves traffic |

## Try it

```bash
helm lint --strict chart
helm template demo chart                       # render locally
helm install books chart --set image.tag=0.1.0
helm test books
helm upgrade books chart --set replicaCount=3 --set autoscaling.enabled=false
helm rollback books 1
```

## Things I learned

- `helm template | kubeconform` in CI catches API mistakes before anything reaches a cluster.
- Leaving `replicas` out of the Deployment when the HPA is on stops every `helm upgrade` from fighting the autoscaler.
- A read-only root filesystem was free here because the Go binary writes nothing to disk; it's the first hardening step I now check for.
