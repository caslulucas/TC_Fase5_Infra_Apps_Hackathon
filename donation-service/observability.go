package main

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"
	"regexp"
	"strings"
	"time"

	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/exporters/otlp/otlplog/otlploghttp"
	"go.opentelemetry.io/otel/exporters/otlp/otlpmetric/otlpmetrichttp"
	"go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp"
	"go.opentelemetry.io/otel/propagation"
	sdklog "go.opentelemetry.io/otel/sdk/log"
	sdkmetric "go.opentelemetry.io/otel/sdk/metric"
	"go.opentelemetry.io/otel/sdk/resource"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	semconv "go.opentelemetry.io/otel/semconv/v1.26.0"
	"go.opentelemetry.io/otel/trace"
)

var validServiceName = regexp.MustCompile(
	`^[a-zA-Z0-9][a-zA-Z0-9._-]{0,62}$`,
)

func sanitizeServiceName(name string) string {
	if !validServiceName.MatchString(name) {
		return "donation-service"
	}

	return name
}

func configureObservability(ctx context.Context) (func(context.Context) error, error) {
	if !strings.EqualFold(os.Getenv("OTEL_ENABLED"), "true") {
		log.Println("OpenTelemetry desativado.")
		return func(context.Context) error { return nil }, nil
	}

	serviceName := sanitizeServiceName(
		os.Getenv("OTEL_SERVICE_NAME"),
	)

	endpoint := os.Getenv("OTEL_EXPORTER_OTLP_TRACES_ENDPOINT")
	if endpoint == "" {
		endpoint = "http://127.0.0.1:4318/v1/traces"
	}

	exporter, err := otlptracehttp.New(
		ctx,
		otlptracehttp.WithEndpointURL(endpoint),
	)
	if err != nil {
		return nil, err
	}

	res, err := resource.New(
		ctx,
		resource.WithAttributes(
			semconv.ServiceName(serviceName),
			attribute.String(
				"deployment.environment.name",
				os.Getenv("OTEL_ENVIRONMENT"),
			),
		),
	)
	if err != nil {
		return nil, err
	}

	provider := sdktrace.NewTracerProvider(
		sdktrace.WithBatcher(exporter),
		sdktrace.WithResource(res),
	)

	otel.SetTracerProvider(provider)

	metricsEndpoint := os.Getenv(
		"OTEL_EXPORTER_OTLP_METRICS_ENDPOINT",
	)

	if metricsEndpoint == "" {
		metricsEndpoint = "http://127.0.0.1:4318/v1/metrics"
	}

	metricExporter, err := otlpmetrichttp.New(
		ctx,
		otlpmetrichttp.WithEndpointURL(metricsEndpoint),
	)

	if err != nil {
		return nil, err
	}

	metricReader := sdkmetric.NewPeriodicReader(
		metricExporter,
		sdkmetric.WithInterval(10*time.Second),
	)

	meterProvider := sdkmetric.NewMeterProvider(
		sdkmetric.WithResource(res),
		sdkmetric.WithReader(metricReader),
	)

	otel.SetMeterProvider(meterProvider)
	otel.SetTextMapPropagator(
		propagation.NewCompositeTextMapPropagator(
			propagation.TraceContext{},
			propagation.Baggage{},
		),
	)

	logExporter, err := otlploghttp.New(ctx)
	if err != nil {
		return nil, err
	}

	logProvider := sdklog.NewLoggerProvider(
		sdklog.WithResource(res),
		sdklog.WithProcessor(
			sdklog.NewBatchProcessor(logExporter),
		),
	)

	otel.SetLoggerProvider(logProvider)

	log.Println("OpenTelemetry configurado para donation-service")

	return func(ctx context.Context) error {
		return errors.Join(
			logProvider.Shutdown(ctx),
			meterProvider.Shutdown(ctx),
			provider.Shutdown(ctx),
		)
	}, nil
}

func instrumentHTTP(handler http.Handler) http.Handler {
	if !strings.EqualFold(os.Getenv("OTEL_ENABLED"), "true") {
		return handler
	}

	return otelhttp.NewHandler(
		handler,
		"donation-service HTTP",
		otelhttp.WithFilter(func(r *http.Request) bool {
			return !strings.HasPrefix(r.URL.Path, "/health")
		}),
	)
}

func startDBSpan(ctx context.Context, operation string) (context.Context, trace.Span) {
	return otel.Tracer("donation-service/database").Start(
		ctx,
		"PostgreSQL "+operation,
		trace.WithAttributes(
			attribute.String("db.system.name", "postgresql"),
			attribute.String("db.operation.name", operation),
		),
	)
}

func startSQSSpan(ctx context.Context) (context.Context, trace.Span) {
	return otel.Tracer("donation-service/messaging").Start(
		ctx,
		"SQS SendMessage",
		trace.WithSpanKind(trace.SpanKindProducer),
		trace.WithAttributes(
			attribute.String("messaging.system", "aws_sqs"),
			attribute.String("messaging.operation.name", "send"),
		),
	)
}

func detachedTraceContext(ctx context.Context) (context.Context, context.CancelFunc) {
	return context.WithTimeout(
		context.WithoutCancel(ctx),
		10*time.Second,
	)
}
