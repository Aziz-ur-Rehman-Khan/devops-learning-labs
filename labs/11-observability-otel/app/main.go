// Command shop is a tiny instrumented service: every request produces a trace and metrics
// that are sent over OTLP to the OpenTelemetry Collector.
package main

import (
	"context"
	"errors"
	"log/slog"
	"math/rand/v2"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetricgrpc"
	"go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracegrpc"
	"go.opentelemetry.io/otel/metric"
	"go.opentelemetry.io/otel/propagation"
	sdkmetric "go.opentelemetry.io/otel/sdk/metric"
	"go.opentelemetry.io/otel/sdk/resource"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	semconv "go.opentelemetry.io/otel/semconv/v1.26.0"
)

func main() {
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	shutdown, err := setupOTel(ctx)
	if err != nil {
		slog.Error("otel setup failed", "err", err)
		os.Exit(1)
	}
	defer shutdown(context.Background())

	meter := otel.Meter("shop")
	orders, _ := meter.Int64Counter("shop.orders", metric.WithDescription("Orders placed"))
	tracer := otel.Tracer("shop")

	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, _ *http.Request) { w.Write([]byte("ok")) })
	mux.HandleFunc("POST /checkout", func(w http.ResponseWriter, r *http.Request) {
		ctx, span := tracer.Start(r.Context(), "charge-card")
		// Simulated work: variable latency and a 5% failure rate, so dashboards and alerts have something to show
		time.Sleep(time.Duration(20+rand.IntN(180)) * time.Millisecond)
		failed := rand.IntN(100) < 5
		span.SetAttributes(attribute.Bool("payment.failed", failed))
		span.End()

		orders.Add(ctx, 1, metric.WithAttributes(attribute.Bool("failed", failed)))
		if failed {
			http.Error(w, "payment declined", http.StatusBadGateway)
			return
		}
		w.Write([]byte("order placed"))
	})

	srv := &http.Server{
		Addr:              ":8080",
		Handler:           otelhttp.NewHandler(mux, "shop"), // HTTP server metrics and spans for every route
		ReadHeaderTimeout: 5 * time.Second,
	}
	go func() {
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			slog.Error("server failed", "err", err)
			stop()
		}
	}()
	<-ctx.Done()
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	_ = srv.Shutdown(shutdownCtx)
}

// setupOTel wires traces and metrics to the collector named in OTEL_EXPORTER_OTLP_ENDPOINT.
func setupOTel(ctx context.Context) (func(context.Context) error, error) {
	// Schemaless avoids a "conflicting Schema URL" error when the SDK's default
	// resource uses a newer semantic-conventions version than the one imported here.
	res, err := resource.Merge(resource.Default(), resource.NewSchemaless(
		semconv.ServiceName("shop"), semconv.ServiceVersion("0.1.0")))
	if err != nil {
		return nil, err
	}
	traceExp, err := otlptracegrpc.New(ctx)
	if err != nil {
		return nil, err
	}
	metricExp, err := otlpmetricgrpc.New(ctx)
	if err != nil {
		return nil, err
	}
	tp := sdktrace.NewTracerProvider(sdktrace.WithBatcher(traceExp), sdktrace.WithResource(res))
	mp := sdkmetric.NewMeterProvider(sdkmetric.WithReader(sdkmetric.NewPeriodicReader(metricExp,
		sdkmetric.WithInterval(10*time.Second))), sdkmetric.WithResource(res))
	otel.SetTracerProvider(tp)
	otel.SetMeterProvider(mp)
	otel.SetTextMapPropagator(propagation.TraceContext{})
	return func(ctx context.Context) error { return errors.Join(tp.Shutdown(ctx), mp.Shutdown(ctx)) }, nil
}
