import logging
import os

from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.trace_exporter import (
    OTLPSpanExporter,
)
from opentelemetry.instrumentation.botocore import BotocoreInstrumentor
from opentelemetry.instrumentation.flask import FlaskInstrumentor
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor

log = logging.getLogger(__name__)


def configure_observability(app):
    enabled = os.getenv("OTEL_ENABLED", "false").lower() == "true"

    if not enabled:
        log.info("OpenTelemetry desativado.")
        return

    service_name = os.getenv(
        "OTEL_SERVICE_NAME",
        "volunteer-service",
    )

    endpoint = os.getenv(
        "OTEL_EXPORTER_OTLP_TRACES_ENDPOINT",
        "http://127.0.0.1:4318/v1/traces",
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

    BotocoreInstrumentor().instrument()

    FlaskInstrumentor().instrument_app(
        app,
        excluded_urls="/health,/health/live,/health/ready",
    )

    log.info(
        "OpenTelemetry configurado para %s",
        service_name,
    )
