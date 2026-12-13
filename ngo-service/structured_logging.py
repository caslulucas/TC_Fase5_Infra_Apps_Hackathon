import json
import logging
import os
import sys
from datetime import datetime, timezone

from opentelemetry import trace
from opentelemetry.logs import SeverityNumber


class JSONFormatter(logging.Formatter):
    def format(self, record):
        span_context = trace.get_current_span().get_span_context()

        payload = {
            "timestamp": datetime.fromtimestamp(
                record.created,
                tz=timezone.utc,
            ).isoformat(),
            "level": record.levelname,
            "service": "ngo-service",
            "message": record.getMessage(),
        }

        if span_context.is_valid:
            payload["trace_id"] = format(
                span_context.trace_id, "032x"
            )
            payload["span_id"] = format(
                span_context.span_id, "016x"
            )

        return json.dumps(payload, ensure_ascii=False)


def configure_json_logging():
    root = logging.getLogger()
    root.setLevel(logging.INFO)

    handler = logging.StreamHandler(sys.stdout)
    handler.setFormatter(JSONFormatter())

    for existing_handler in root.handlers[:]:
        if getattr(existing_handler, "_solidarytech_json", False):
            root.removeHandler(existing_handler)

    handler._solidarytech_json = True
    root.addHandler(handler)


class OpenTelemetryLogHandler(logging.Handler):
    def __init__(self, otel_logger):
        super().__init__(level=logging.INFO)
        self.otel_logger = otel_logger

    def emit(self, record):
        severity_map = {
            logging.DEBUG: SeverityNumber.DEBUG,
            logging.INFO: SeverityNumber.INFO,
            logging.WARNING: SeverityNumber.WARN,
            logging.ERROR: SeverityNumber.ERROR,
            logging.CRITICAL: SeverityNumber.FATAL,
        }

        severity = severity_map.get(
            record.levelno,
            SeverityNumber.INFO,
        )

        span_context = trace.get_current_span().get_span_context()

        attributes = {
            "service": "ngo-service",
            "logger.name": record.name,
        }

        if span_context.is_valid:
            attributes["trace_id"] = format(
                span_context.trace_id, "032x"
            )
            attributes["span_id"] = format(
                span_context.span_id, "016x"
            )

        self.otel_logger.emit(
            severity_number=severity,
            severity_text=record.levelname,
            body=record.getMessage(),
            attributes=attributes,
        )