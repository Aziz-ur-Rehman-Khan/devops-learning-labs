# Lab 10: Software supply-chain security

Proving where an image came from and what is inside it: an SBOM for every image, a keyless signature tied to this repository's workflow, build provenance, and a Kubernetes admission policy that refuses anything else. The pipeline is [`.github/workflows/supply-chain.yml`](../../.github/workflows/supply-chain.yml).

## The idea in one minute

Attacks like SolarWinds and the xz backdoor didn't break into production directly; they poisoned what was **built and shipped**. Supply-chain security answers three questions for every artifact:

1. **What's in it?** An **SBOM** (software bill of materials) lists every package and version, so when the next big CVE lands you can search for it in seconds.
2. **Who built it, and how?** **Provenance** (SLSA) records the source commit, workflow and builder.
3. **Has it been changed since?** A **signature** proves the image is exactly what the pipeline produced.

**Keyless signing** (Sigstore/Cosign) uses the workflow's short-lived OIDC identity instead of a private key, so there's no signing key to store, rotate or leak. Signatures are logged in the public Rekor transparency log.

```
commit ─► build (BuildKit SBOM + provenance) ─► Syft SBOM ─► Grype gate ─► cosign sign + attest ─► GHCR
                                                                                              │
                                     Kubernetes admission (Kyverno): signed by this workflow? ◄┘
                                          yes → run (tag pinned to the verified digest)   no → reject
```

## What's in here

| File | What it shows |
|------|---------------|
| `supply-chain.yml` | BuildKit SBOM and `provenance: mode=max`, Syft SPDX SBOM, Grype gate on critical CVEs, keyless `cosign sign` and `cosign attest`, GitHub artifact attestation, verification step |
| `kyverno/require-signed-images.yaml` | Admission policy: only images signed by this workflow on `main` may run; tags are rewritten to the verified digest |
| `kyverno/baseline-policies.yaml` | Policy as code for every pod: no `:latest`, memory limits required, non-root required |

## Try it

Verify a published image yourself:

```bash
IMAGE=ghcr.io/aziz-ur-rehman-khan/02-go-multistage-api:sha-<commit>

cosign verify "$IMAGE" \
  --certificate-identity-regexp '^https://github.com/Aziz-ur-Rehman-Khan/devops-learning-labs/' \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com

cosign download attestation "$IMAGE" | jq -r .payload | base64 -d | jq '.predicate.packages | length'
gh attestation verify oci://"$IMAGE" --owner Aziz-ur-Rehman-Khan
```

Enforce it in a cluster with Kyverno installed:

```bash
kubectl apply -f kyverno/
kubectl label namespace books-prod supply-chain=enforced
kubectl -n books-prod run test --image=nginx:latest   # rejected by both policies
```

## Things I learned

- Signing a **tag** proves little because tags move; everything here signs and verifies the **digest**.
- Keyless signing removed the hardest part of signing (protecting the key) and made the signer's identity readable: a workflow path on a branch.
- Policies like `require-non-root` are most useful when they match what the CI scanners check, so developers hear the same rule twice before it blocks a deploy.
