import logging
import os

from opentelemetry import trace
from opentelemetry.exporter.otlp.proto.http.log_exporter import (
    OTLPLogExporter,
)
from opentelemetry.exporter.otlp.proto.http.trace_exporter import (
    OTLPSpanExporter,
)
from opentelemetry.instrumentation.botocore import BotocoreInstrumentor
from opentelemetry.instrumentation.flask import FlaskInstrumentor
from opentelemetry.sdk.logs import LoggerProvider
from opentelemetry.sdk.logs.export import BatchLogRecordProcessor
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor

from structured_logging import OpenTelemetryLogHandler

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

    logs_endpoint = os.getenv(
        "OTEL_EXPORTER_OTLP_LOGS_ENDPOINT",
        "http://127.0.0.1:4318/v1/logs",
    )

    log_provider = LoggerProvider(resource=resource)

    log_exporter = OTLPLogExporter(
        endpoint=logs_endpoint,
        timeout=5,
    )

    log_provider.add_log_record_processor(
        BatchLogRecordProcessor(log_exporter)
    )

    root_logger = logging.getLogger()

    for existing_handler in root_logger.handlers[:]:
        if getattr(existing_handler, "_solidarytech_otel", False):
            root_logger.removeHandler(existing_handler)

    otel_handler = OpenTelemetryLogHandler(
        log_provider.get_logger("volunteer-service")
    )

    otel_handler._solidarytech_otel = True
    root_logger.addHandler(otel_handler)

    BotocoreInstrumentor().instrument()

    FlaskInstrumentor().instrument_app(
        app,
        excluded_urls="/health,/health/live,/health/ready",
    )

    log.info(
        "OpenTelemetry configurado para %s",
        service_name,
    )
