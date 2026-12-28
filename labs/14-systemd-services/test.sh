#!/usr/bin/env bash
# Verifies the unit files with systemd's own tools inside an Ubuntu container.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

docker run --rm -v "$here:/lab:ro" ubuntu:24.04 bash -euo pipefail -c '
  apt-get update -qq >/dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq systemd podman >/dev/null
  install -m 755 /bin/true /usr/local/bin/books-api   # stand-in binary so ExecStart resolves
  cp /lab/units/* /etc/systemd/system/
  echo "== systemd-analyze verify =="
  systemd-analyze verify /etc/systemd/system/books-api.service /etc/systemd/system/books-backup.service /etc/systemd/system/books-backup.timer
  echo "== timer schedule =="
  systemd-analyze calendar "*-*-* 00/6:00:00" | grep -E "Normalized|Next elapse"
  echo "== quadlet generates a valid service =="
  mkdir -p /etc/containers/systemd && cp /lab/quadlet/books-api.container /etc/containers/systemd/
  /usr/lib/systemd/system-generators/podman-system-generator --dryrun 2>/dev/null | grep -E "^ExecStart=|^\[Service\]" | head -3
  echo "all checks passed"
'
