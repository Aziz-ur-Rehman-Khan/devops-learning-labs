#!/usr/bin/env bash
# Functional test: a "server" container applies the firewall, a "client" container probes it.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
net="fw-lab-$$"

# shellcheck disable=SC2329  # invoked by the EXIT trap
cleanup() { docker rm -f fw-server fw-client >/dev/null 2>&1 || true; docker network rm "$net" >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker network create --subnet 172.30.0.0/24 "$net" >/dev/null
docker run -d --name fw-server --network "$net" --ip 172.30.0.10 --cap-add NET_ADMIN -v "$here:/lab:ro" ubuntu:24.04 sleep infinity >/dev/null
docker run -d --name fw-client --network "$net" --ip 172.30.0.20 ubuntu:24.04 sleep infinity >/dev/null

docker exec fw-server bash -c 'apt-get update -qq >/dev/null && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq nftables python3 >/dev/null'
docker exec fw-client bash -c 'apt-get update -qq >/dev/null && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl >/dev/null'

# Start listeners on an allowed port (80) and a port that must stay closed (9000)
docker exec -d fw-server python3 -m http.server 80
docker exec -d fw-server python3 -m http.server 9000
sleep 2

probe() { docker exec fw-client curl -s -o /dev/null --max-time 3 -w '%{http_code}' "http://172.30.0.10:$1/" || true; }
fail=0
expect() { # expect <port> <code> <description>
  if [ "$(probe "$1")" = "$2" ]; then echo "PASS $3"; else echo "FAIL $3"; fail=1; fi
}

expect 9000 200 "port 9000 is reachable before the firewall (so the test is meaningful)"

echo "== syntax check, then load =="
docker exec fw-server nft -c -f /lab/nftables.conf
docker exec fw-server nft -f /lab/nftables.conf

expect 80 200 "port 80 is open"
expect 9000 000 "port 9000 is blocked by default-deny"
exit "$fail"
