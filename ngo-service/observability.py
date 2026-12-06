import logging
import os
from contextlib import contextmanager

from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.trace_exporter import (
    OTLPSpanExporter,
)
from opentelemetry.instrumentation.flask import FlaskInstrumentor
from opentelemetry.instrumentation.psycopg2 import Psycopg2Instrumentor
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.trace import SpanKind

log = logging.getLogger(__name__)


def configure_observability(app):
    enabled = os.getenv(
        "OTEL_ENABLED", "false"
    ).lower() == "true"

    if not enabled:
        log.info("OpenTelemetry desativado.")
        return

    service_name = os.getenv(
        "OTEL_SERVICE_NAME",
        "ngo-service",
    )

    endpoint = os.getenv(
        "OTEL_EXPORTER_OTLP_TRACES_ENDPOINT",
        "http://localhost:4318/v1/traces",
    )

    resource = Resource.create(
        {
            "service.name": service_name,
            "deployment.environment.name": os.getenv(
                "OTEL_ENVIRONMENT",
                "development",
            ),
        }
    )

    provider = TracerProvider(resource=resource)

    exporter = OTLPSpanExporter(
        endpoint=endpoint,
        timeout=5,
    )

    provider.add_span_processor(
        BatchSpanProcessor(exporter)
    )

    trace.set_tracer_provider(provider)


    Psycopg2Instrumentor().instrument(tracer_provider=provider)

    FlaskInstrumentor().instrument_app(
        app,
        excluded_urls="/health,/health/live,/health/ready",
    )


    log.info(
        "OpenTelemetry configurado para %s",
        service_name,
    )

@contextmanager
def trace_db_operation(operation):
    tracer = trace.get_tracer("ngo-service.database")

    with tracer.start_as_current_span(
        f"PostgreSQL {operation}",
        kind=SpanKind.CLIENT,
        attributes={
            "db.system.name": "postgresql",
            "db.operation.name": operation,
        },
    ):
        yield