#!/usr/bin/env bash
# Creates a local kind cluster, installs Argo CD and Argo Rollouts, then hands control to Git.
set -euo pipefail
cd "$(dirname "$0")"

ARGOCD_VERSION="v3.1.5"
ROLLOUTS_VERSION="v1.8.3"

kind create cluster --config kind-config.yaml

kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side -f "https://raw.githubusercontent.com/argoproj/argo-cd/${ARGOCD_VERSION}/manifests/install.yaml"

kubectl create namespace argo-rollouts --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argo-rollouts -f "https://github.com/argoproj/argo-rollouts/releases/download/${ROLLOUTS_VERSION}/install.yaml"

kubectl -n argocd rollout status deploy/argocd-server --timeout=300s

# From here on, nothing is applied by hand: the root app syncs everything in argocd/apps from Git.
kubectl apply -n argocd -f argocd/root-app.yaml

echo "Argo CD admin password:"
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
echo "UI: kubectl -n argocd port-forward svc/argocd-server 8080:443  ->  https://localhost:8080"
