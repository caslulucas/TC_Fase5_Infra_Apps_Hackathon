#!/usr/bin/env bash

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SERVICE="$ROOT/ngo-service"
PYTHON="$SERVICE/.venv/bin/python"

if [[ ! -x "$PYTHON" ]]; then
    echo "ERRO: ambiente virtual NGO não encontrado."
    exit 1
fi

MODE="${1:-fast}"

echo "=================================="
echo "SolidaryTech | NGO | $MODE"
echo "=================================="

cd "$SERVICE"

echo "[1] Python syntax"
"$PYTHON" -m compileall -q app.py observability.py

echo "[2] Ruff"
"$PYTHON" -m ruff check app.py observability.py tests

echo "[3] Pytest"
OTEL_ENABLED=false "$PYTHON" -m pytest -q tests

if [[ "$MODE" == "full" ]]; then
    echo "[4] Bandit"
    "$PYTHON" -m bandit -q -r app.py observability.py

    echo "[5] Dependencies"
    "$PYTHON" -m pip check
elif [[ "$MODE" != "fast" ]]; then
    echo "Modo inválido: $MODE"
    exit 2
fi

echo
echo "NGO VALIDATION PASSED"
