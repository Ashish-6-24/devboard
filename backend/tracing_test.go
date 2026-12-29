package main

import (
	"context"
	"testing"

	"go.opentelemetry.io/otel"
)

func TestInitTracingConfiguresPropagatorAndShutdown(t *testing.T) {
	t.Setenv("OTEL_EXPORTER_OTLP_ENDPOINT", "http://127.0.0.1:4317")
	t.Setenv("OTEL_EXPORTER_OTLP_INSECURE", "true")

	shutdown := initTracing(context.Background())
	if shutdown == nil {
		t.Fatal("initTracing() returned nil shutdown function")
	}
	defer shutdown()

	fields := otel.GetTextMapPropagator().Fields()
	if len(fields) == 0 {
		t.Errorf("expected composite propagator fields to be configured, got %v", fields)
	}
}

func TestInitTracingReturnsNoopOnBadEndpoint(t *testing.T) {
	t.Setenv("OTEL_EXPORTER_OTLP_ENDPOINT", "://bad-endpoint")

	shutdown := initTracing(context.Background())
	if shutdown == nil {
		t.Fatal("initTracing() returned nil shutdown function on invalid endpoint")
	}
	// Must not panic or fail.
	shutdown()
}
