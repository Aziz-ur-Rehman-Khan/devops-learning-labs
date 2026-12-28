#!/usr/bin/env bash
# Validates the user data against cloud-init's schema and checks the embedded configs with their own tools.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

docker run --rm --cap-add NET_ADMIN -v "$here:/lab:ro" ubuntu:24.04 bash -euo pipefail -c '
  apt-get update -qq >/dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq cloud-init nftables openssh-server podman python3-yaml >/dev/null 2>&1

  echo "== cloud-init schema =="
  cloud-init schema --config-file /lab/cloud-init.yaml

  echo "== extract embedded files =="
  python3 - <<PY
import yaml, os
cfg = yaml.safe_load(open("/lab/cloud-init.yaml"))
for f in cfg["write_files"]:
    os.makedirs(os.path.dirname(f["path"]), exist_ok=True)
    open(f["path"], "w").write(f["content"])
    print("wrote", f["path"])
PY

  echo "== nftables syntax =="
  nft -c -f /etc/nftables.conf
  echo ok

  echo "== sshd config =="
  mkdir -p /run/sshd && ssh-keygen -A >/dev/null
  sshd -t
  echo ok

  echo "== quadlet units generate =="
  /usr/lib/systemd/system-generators/podman-system-generator --dryrun 2>/dev/null | grep -c "^ExecStart=/usr/bin/podman"
  echo "all checks passed"
'
