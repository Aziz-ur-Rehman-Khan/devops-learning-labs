#!/usr/bin/env bash
# Starts the WAF and API, then sends normal and malicious requests and checks the status codes.
set -euo pipefail
cd "$(dirname "$0")"

# shellcheck disable=SC2329  # invoked by the EXIT trap
cleanup() { docker compose down -v >/dev/null 2>&1 || true; }
trap cleanup EXIT

docker compose up -d --build >/dev/null
for _ in $(seq 1 30); do
  curl -fs -o /dev/null localhost:8080/healthz && break
  sleep 2
done

fail=0
check() { # check <expected status> <description> <curl args...>
  local want="$1" desc="$2"; shift 2
  local got
  got=$(curl -s -o /dev/null -w '%{http_code}' "$@")
  if [ "$got" = "$want" ]; then echo "PASS $desc ($got)"; else echo "FAIL $desc (got $got, want $want)"; fail=1; fi
}

check 201 "normal POST reaches the API"     -X POST localhost:8080/books -H 'content-type: application/json' -d '{"title":"Site Reliability Engineering","author":"Betsy Beyer"}'
check 200 "normal GET reaches the API"      localhost:8080/books
check 403 "SQL injection is blocked"        "localhost:8080/books?id=1%27%20OR%20%271%27%3D%271"
check 403 "XSS is blocked"                  "localhost:8080/books?q=%3Cscript%3Ealert(1)%3C%2Fscript%3E"
check 403 "path traversal is blocked"       "localhost:8080/books?file=../../../../etc/passwd"
check 403 "scanner user agent is blocked"   -A "sqlmap/1.8" localhost:8080/books
check 403 "custom virtual patch on /admin"  localhost:8080/admin
check 405 "disallowed method is refused"    -X TRACE localhost:8080/books

exit "$fail"
