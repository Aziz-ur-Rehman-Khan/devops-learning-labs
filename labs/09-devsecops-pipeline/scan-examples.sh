#!/usr/bin/env bash
# Runs the same scanners as CI against the deliberately insecure examples, so you can see findings locally.
set -uo pipefail
cd "$(dirname "$0")/insecure-examples" || exit 1

echo "== hadolint: Dockerfile best practices =="
docker run --rm -i hadolint/hadolint < Dockerfile

echo "== Checkov: Dockerfile and Kubernetes policies =="
docker run --rm -v "$PWD:/src" bridgecrew/checkov -d /src --framework dockerfile,kubernetes --compact --quiet

echo "== Semgrep: insecure code patterns =="
docker run --rm -v "$PWD:/src" semgrep/semgrep semgrep scan --config p/nodejs --config p/command-injection /src

echo "== Trivy: misconfigurations =="
docker run --rm -v "$PWD:/src" aquasec/trivy:latest config /src
