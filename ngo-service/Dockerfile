FROM python:3.14-alpine AS builder

ENV PIP_NO_CACHE_DIR=1

WORKDIR /build

RUN apk upgrade --no-cache \
    && python -m venv /opt/venv

COPY requirements.txt requirements-otel.txt ./

RUN /opt/venv/bin/pip install \
    --no-cache-dir \
    -r requirements-otel.txt \
    && rm -rf \
    /opt/venv/lib/python3.14/site-packages/pip \
    /opt/venv/lib/python3.14/site-packages/pip-*.dist-info

FROM python:3.14-alpine

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=8081 \
    OTEL_ENABLED=false \
    PATH="/opt/venv/bin:$PATH"

WORKDIR /app

RUN apk upgrade --no-cache \
    && apk add --no-cache postgresql-libs \
    && rm -rf \
    /usr/local/lib/python3.14/site-packages/pip \
    /usr/local/lib/python3.14/site-packages/pip-*.dist-info \
    && addgroup -S appgroup \
    && adduser -S -G appgroup appuser

COPY --from=builder /opt/venv /opt/venv

COPY app.py observability.py structured_logging.py ./

USER appuser

EXPOSE 8081

CMD ["sh", "-c", "gunicorn --bind 0.0.0.0:${PORT} --workers 2 --threads 2 --timeout 30 app:app"]
