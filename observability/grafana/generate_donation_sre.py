import json
from pathlib import Path

DS_UID = "solidarytech-prometheus"

PREFIX = "solidarytech:donation:"

PANELS = [
    (
        "Disponibilidade observada",
        "availability:ratio30d",
        "percentunit",
        0,
        0,
    ),
    (
        "Latência dentro do SLO",
        "latency:ratio30d",
        "percentunit",
        6,
        0,
    ),
    (
        "Error Budget restante - Disponibilidade",
        "availability:error_budget_remaining30d",
        "percentunit",
        12,
        0,
    ),
    (
        "Error Budget restante - Latência",
        "latency:error_budget_remaining30d",
        "percentunit",
        18,
        0,
    ),
    (
        "Burn Rate - Disponibilidade",
        "availability:burn_rate5m",
        "none",
        0,
        5,
    ),
    (
        "Burn Rate - Latência",
        "latency:burn_rate5m",
        "none",
        6,
        5,
    ),
    (
        "Requisições POST por segundo",
        "http_requests:rate5m",
        "reqps",
        12,
        5,
    ),
    (
        "Erros HTTP 5xx por segundo",
        "http_errors:rate5m",
        "reqps",
        18,
        5,
    ),
]


def create_panel(index, title, metric, unit, x, y):
    return {
        "id": index,
        "type": "stat",
        "title": title,
        "datasource": {
            "type": "prometheus",
            "uid": DS_UID,
        },
        "gridPos": {
            "h": 5,
            "w": 6,
            "x": x,
            "y": y,
        },
        "targets": [
            {
                "refId": "A",
                "expr": PREFIX + metric,
                "instant": True,
                "range": False,
            }
        ],
        "fieldConfig": {
            "defaults": {
                "unit": unit,
                "noValue": "Sem dados",
            },
            "overrides": [],
        },
        "options": {
            "reduceOptions": {
                "calcs": ["lastNotNull"],
                "fields": "",
                "values": False,
            },
            "orientation": "auto",
            "textMode": "auto",
            "colorMode": "value",
            "graphMode": "area",
            "justifyMode": "auto",
        },
    }


dashboard = {
    "uid": "solidarytech-donation-sre",
    "title": "SolidaryTech | Donation SRE",
    "tags": [
        "solidarytech",
        "donation",
        "sre",
        "slo",
        "error-budget",
    ],
    "timezone": "browser",
    "schemaVersion": 41,
    "version": 1,
    "refresh": "30s",
    "time": {
        "from": "now-1h",
        "to": "now",
    },
    "annotations": {
        "list": [],
    },
    "panels": [
        {
            "id": 100,
            "type": "text",
            "title": "Observações sobre os SLOs",
            "gridPos": {
                "h": 3,
                "w": 24,
                "x": 0,
                "y": 0,
            },
            "options": {
                "mode": "markdown",
                "content": (
                    "### SolidaryTech - Donation Hot Path\n\n"
                    "**SLOs propostos:** disponibilidade 99,9% "
                    "e latência de 95% das requisições POST "
                    "abaixo de 250 ms.\n\n"
                    "**Atenção:** os indicadores de 30 dias "
                    "utilizam apenas o histórico disponível. "
                    "Não representam cumprimento comprovado "
                    "de um SLO mensal completo."
                ),
            },
        }
    ],
}

for index, (title, metric, unit, x, y) in enumerate(
    PANELS,
    start=1,
):
    dashboard["panels"].append(
        create_panel(
            index,
            title,
            metric,
            unit,
            x,
            y + 3,
        )
    )

output = Path(
    "observability/grafana/dashboards/donation-sre.json"
)

output.write_text(
    json.dumps(
        dashboard,
        indent=2,
        ensure_ascii=False,
    )
    + "\n",
    encoding="utf-8",
)

print(f"Dashboard gerado: {output}")
print(f"Painéis de métricas: {len(PANELS)}")
