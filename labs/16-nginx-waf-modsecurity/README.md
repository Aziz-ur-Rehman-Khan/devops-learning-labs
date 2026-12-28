# Lab 16: Nginx WAF with ModSecurity and the OWASP Core Rule Set

A web application firewall in front of the books API. Normal requests pass through; SQL injection, cross-site scripting, path traversal and known attack tools are blocked before they reach the app. A test script fires each attack and checks the response.

> Builds the API from lab 02 (`../02-go-multistage-api`).

## The idea in one minute

A **WAF** inspects HTTP requests and blocks ones that look like attacks. **ModSecurity** is the open-source WAF engine; the **OWASP Core Rule Set (CRS)** is the community-maintained rule set that detects the OWASP Top 10 attack classes.

CRS uses **anomaly scoring**: each suspicious pattern adds points, and the request is blocked once the total reaches a threshold. The **paranoia level** (1 to 4) trades protection against false positives. Start at 1 or 2, tune exclusions, then raise it.

A WAF doesn't fix vulnerable code, but it buys time: a **virtual patch** can block an exploit at the edge on the day it's announced, while the real fix goes through review.

```
client ──► Nginx + ModSecurity + CRS (port 8080) ──► books API (not exposed)
              403 for attacks, 429 for floods
```

## What's in here

| File | What it shows |
|------|---------------|
| `compose.yaml` | Official CRS image as a reverse proxy, paranoia level 2, anomaly thresholds, allowed HTTP methods, JSON audit log to stdout; the API is reachable only through the WAF |
| `rules/before-crs.conf` | Custom rules: a virtual patch for `/admin`, a per-IP rate limit (100 requests a minute) and a tuning exclusion for `/healthz` |
| `test.sh` | 8 checks: two normal requests pass; SQLi, XSS, path traversal, a scanner user agent, the virtual patch and a disallowed method are refused |

## Try it

```bash
./test.sh
# PASS normal POST reaches the API (201)
# PASS normal GET reaches the API (200)
# PASS SQL injection is blocked (403)
# PASS XSS is blocked (403)
# PASS path traversal is blocked (403)
# PASS scanner user agent is blocked (403)
# PASS custom virtual patch on /admin (403)
# PASS disallowed method is refused (405)
```

See why something was blocked: `docker compose logs waf | grep '"id"'` shows the matched rule IDs and the anomaly score.

## Things I learned

- Turn the WAF on in **detection-only** mode first (`MODSEC_RULE_ENGINE=DetectionOnly`) and read the audit log for a week before blocking; otherwise real users get 403s.
- Rule exclusions should be as narrow as possible (one rule, one parameter, one path), never "turn off the engine for this app".
- Not exposing the API port at all is what makes the WAF meaningful; otherwise attackers simply go around it.
