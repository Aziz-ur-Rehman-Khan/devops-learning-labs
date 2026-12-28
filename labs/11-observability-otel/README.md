# Lab 11: Observability with OpenTelemetry

A small checkout service instrumented with OpenTelemetry, sending traces and metrics through the OpenTelemetry Collector to Prometheus, Jaeger and Grafana. One command starts the whole stack, including a load generator, so the dashboard fills itself.

## The idea in one minute

**Monitoring** tells you *that* something is wrong; **observability** lets you ask *why* without shipping new code. It rests on three signals:

- **Metrics:** numbers over time (requests per second, error rate, latency). Cheap, good for alerts.
- **Traces:** the path of one request through services, with timings for each step. Good for "where is it slow?"
- **Logs:** detailed events. Good for "what exactly happened?"

**OpenTelemetry** is the vendor-neutral standard for producing these signals. Apps send OTLP to a **Collector**, which can forward to any backend, so switching from Jaeger to Tempo or Datadog is a config change, not a code change.

```
shop (Go + OTel SDK) ──OTLP──► OTel Collector ──► Prometheus ──► Grafana (dashboards, alerts)
                                             └──► Jaeger (traces)
```

## What's in here

| Concept | Where | Why it matters |
|---------|-------|----------------|
| Auto-instrumented HTTP | `otelhttp.NewHandler` in `app/main.go` | Every request gets a span and latency histogram with no per-route code |
| Custom span and metric | `charge-card` span, `shop.orders` counter | Business events next to technical ones |
| Collector pipelines | `otel/collector.yaml` | Batching, memory limits and fan-out in one place |
| Golden signals dashboard | `grafana/dashboards/shop.json` | Traffic, errors, latency percentiles, provisioned as code |
| SLO alerts | `prometheus/alerts.yml` | Page on error budget burn (>2% failures for 2 min), ticket on slow p95 |
| Dashboards and data sources as code | `grafana/provisioning/` | Grafana is reproducible, like Jenkins in lab 03 |

## Try it

```bash
docker compose up --build -d
```

| UI | URL | Look for |
|----|-----|----------|
| Grafana | http://localhost:3000 | Labs → "Shop: golden signals" |
| Prometheus | http://localhost:9090/alerts | `CheckoutErrorRateHigh` firing (the service fails ~5% of payments on purpose) |
| Jaeger | http://localhost:16686 | Service `shop`: each trace shows the HTTP span and the nested `charge-card` span |

Tested locally: after one minute, Prometheus showed about 155 successful and 13 failed orders, a p95 latency of about 235 ms, and Jaeger listed the `shop` service.

## Things I learned

- Averages hide pain. p95 and p99 latency show what the slowest users feel; the dashboard plots all three.
- Alerting on symptoms users feel (error rate, latency) beats alerting on causes (CPU at 80%), which page people for things nobody notices.
- My first run produced no data: the SDK's default resource and my semantic-conventions import used different schema versions, so setup failed. `resource.NewSchemaless` fixed it, and the lesson was to log and fail loudly when telemetry setup breaks.
