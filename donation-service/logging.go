package main

import (
	"context"
	"log/slog"
	"os"

	"go.opentelemetry.io/contrib/bridges/otelslog"
	"go.opentelemetry.io/otel/trace"
)

var structuredLogger = slog.New(
	slog.NewJSONHandler(
		os.Stdout,
		&slog.HandlerOptions{
			Level: slog.LevelInfo,
		},
	),
).With(
	"service", "donation-service",
)

var otelStructuredLogger = slog.New(
	otelslog.NewHandler("donation-service"),
)

func logWithTrace(
	ctx context.Context,
	level slog.Level,
	message string,
	attrs ...any,
) {
	spanContext := trace.SpanContextFromContext(ctx)

	if spanContext.IsValid() {
		attrs = append(
			attrs,
			"trace_id", spanContext.TraceID().String(),
			"span_id", spanContext.SpanID().String(),
		)
	}

	structuredLogger.Log(
		ctx,
		level,
		message,
		attrs...,
	)

	otelStructuredLogger.Log(
		ctx,
		level,
		message,
		attrs...,
	)
}
