import logging
import os
import sys
import time
import uuid

import boto3
from boto3.dynamodb.conditions import Key
from botocore.exceptions import BotoCoreError, ClientError
from dotenv import load_dotenv
from flask import Flask, jsonify, request
from structured_logging import configure_json_logging

from observability import configure_observability


configure_json_logging()
log = logging.getLogger(__name__)

load_dotenv()

app = Flask(__name__)

configure_observability(app)

AWS_REGION = os.getenv("AWS_REGION", "us-east-1")
DYNAMODB_TABLE = os.getenv("AWS_DYNAMODB_TABLE")
DYNAMODB_ENDPOINT = os.getenv("AWS_DYNAMODB_ENDPOINT")

if not DYNAMODB_TABLE:
    log.critical("Erro: AWS_DYNAMODB_TABLE não definida.")
    sys.exit(1)

dynamodb_config = {
    "service_name": "dynamodb",
    "region_name": AWS_REGION,
}

if DYNAMODB_ENDPOINT:
    dynamodb_config["endpoint_url"] = DYNAMODB_ENDPOINT
    log.info(
        "Utilizando endpoint DynamoDB customizado: %s",
        DYNAMODB_ENDPOINT,
    )

try:
    dynamodb = boto3.resource(**dynamodb_config)
    table = dynamodb.Table(DYNAMODB_TABLE)
    log.info("Tabela DynamoDB configurada: %s", DYNAMODB_TABLE)
except (BotoCoreError, ClientError) as exc:
    log.critical("Falha ao configurar DynamoDB: %s", exc)
    sys.exit(1)


@app.route("/health/live", methods=["GET"])
def liveness():
    return jsonify(
        {
            "status": "ok",
            "service": "volunteer-service",
        }
    ), 200


@app.route("/health/ready", methods=["GET"])
def readiness():
    try:
        table.load()
        return jsonify(
            {
                "status": "ready",
                "service": "volunteer-service",
                "dynamodb": "ok",
            }
        ), 200
    except (BotoCoreError, ClientError) as exc:
        log.error("DynamoDB indisponível: %s", exc)
        return jsonify(
            {
                "status": "not_ready",
                "service": "volunteer-service",
                "dynamodb": "unavailable",
            }
        ), 503


@app.route("/health", methods=["GET"])
def health():
    return liveness()


@app.route("/volunteers", methods=["POST"])
def register_volunteer():
    data = request.get_json(silent=True)

    if not data or not all(
        key in data for key in ("name", "email", "ngo_id")
    ):
        return jsonify({"error": "Campos obrigatórios ausentes"}), 400

    name = str(data["name"]).strip()
    email = str(data["email"]).strip()

    if not name or not email:
        return jsonify({"error": "Nome e e-mail são obrigatórios"}), 400

    try:
        ngo_id = int(data["ngo_id"])
    except (TypeError, ValueError):
        return jsonify({"error": "ngo_id deve ser um número inteiro"}), 400

    if ngo_id <= 0:
        return jsonify({"error": "ngo_id deve ser maior que zero"}), 400

    volunteer_id = str(uuid.uuid4())

    item = {
        "volunteer_id": volunteer_id,
        "name": name,
        "email": email,
        "ngo_id": ngo_id,
        "registered_at": int(time.time()),
    }

    try:
        table.put_item(Item=item)

        log.info(
            "Voluntário %s registrado para NGO %s",
            volunteer_id,
            ngo_id,
        )

        return jsonify(item), 201

    except (BotoCoreError, ClientError) as exc:
        log.error("Erro ao salvar voluntário no DynamoDB: %s", exc)
        return jsonify(
            {"error": "Erro interno ao processar dados"}
        ), 500


@app.route("/volunteers/<int:ngo_id>", methods=["GET"])
def get_volunteers_by_ngo(ngo_id):
    if ngo_id <= 0:
        return jsonify({"error": "ngo_id deve ser maior que zero"}), 400

    try:
        response = table.query(
            IndexName="ngo_id-index",
            KeyConditionExpression=Key("ngo_id").eq(ngo_id),
        )

        log.info(
            "Consulta de voluntários realizada com sucesso"
        )

        return jsonify(response.get("Items", [])), 200

    except (BotoCoreError, ClientError) as exc:
        log.error("Erro ao buscar voluntários no DynamoDB: %s", exc)
        return jsonify({"error": "Erro interno"}), 500


if __name__ == "__main__":
    port = int(os.getenv("PORT", "8083"))
    # Bind on all interfaces is required for container networking.
    app.run(host="0.0.0.0", port=port)  # nosec B104
