import logging
import os
import sys

import psycopg2
from dotenv import load_dotenv
from flask import Flask, jsonify, request
from psycopg2.extras import RealDictCursor
from psycopg2.pool import SimpleConnectionPool
from structured_logging import configure_json_logging

from observability import configure_observability, trace_db_operation


configure_json_logging()

log = logging.getLogger(__name__)

load_dotenv()

app = Flask(__name__)

configure_observability(app)

DATABASE_URL = os.getenv("DATABASE_URL")

if not DATABASE_URL:
    log.critical("Erro: DATABASE_URL não definida.")
    sys.exit(1)

try:
    pool = SimpleConnectionPool(
        minconn=1,
        maxconn=10,
        dsn=DATABASE_URL,
    )

    log.info(
        "Pool de conexões PostgreSQL configurado para ngo-service."
    )

except psycopg2.Error as exc:
    log.critical("Erro ao configurar PostgreSQL: %s", exc)
    sys.exit(1)


@app.route("/health", methods=["GET"])
def health():
    return liveness()


@app.route("/health/live", methods=["GET"])
def liveness():
    return jsonify(
        {
            "status": "ok",
            "service": "ngo-service",
        }
    ), 200


@app.route("/health/ready", methods=["GET"])
def readiness():
    conn = None

    try:
        conn = pool.getconn()

        with conn.cursor() as cur:
            cur.execute("SELECT 1")
            cur.fetchone()

        return jsonify(
            {
                "status": "ready",
                "service": "ngo-service",
                "postgresql": "ok",
            }
        ), 200

    except psycopg2.Error as exc:
        log.error("PostgreSQL indisponível: %s", exc)

        return jsonify(
            {
                "status": "not_ready",
                "service": "ngo-service",
                "postgresql": "unavailable",
            }
        ), 503

    finally:
        if conn is not None:
            pool.putconn(conn)


@app.route("/ngos", methods=["POST"])
def create_ngo():
    data = request.get_json(silent=True)

    if not data or not all(
        key in data for key in ("name", "email", "cause", "city")
    ):
        return jsonify(
            {"error": "Campos obrigatórios ausentes"}
        ), 400

    name = str(data["name"]).strip()
    email = str(data["email"]).strip().lower()
    cause = str(data["cause"]).strip()
    city = str(data["city"]).strip()

    if not all((name, email, cause, city)):
        return jsonify(
            {"error": "Campos obrigatórios não podem ser vazios"}
        ), 400

    if "@" not in email or "." not in email.split("@")[-1]:
        return jsonify(
            {"error": "E-mail inválido"}
        ), 400

    conn = pool.getconn()

    try:
        # OpenTelemetry: span da operação PostgreSQL INSERT
        with trace_db_operation("INSERT"), conn.cursor(
            cursor_factory=RealDictCursor
        ) as cur:
            cur.execute(
                """
                    INSERT INTO ngos (name, email, cause, city)
                    VALUES (%s, %s, %s, %s)
                    RETURNING *
                    """,
                (name, email, cause, city),
            )

            new_ngo = cur.fetchone()

        conn.commit()

        log.info(
            "ONG %s criada com id %s",
            new_ngo["name"],
            new_ngo["id"],
        )

        return jsonify(new_ngo), 201

    except psycopg2.IntegrityError:
        conn.rollback()

        return jsonify(
            {"error": "E-mail já cadastrado"}
        ), 409

    except psycopg2.Error as exc:
        conn.rollback()

        log.error("Erro ao criar ONG: %s", exc)

        return jsonify(
            {"error": "Erro interno"}
        ), 500

    finally:
        pool.putconn(conn)


@app.route("/ngos", methods=["GET"])
def get_ngos():
    conn = pool.getconn()

    try:
        # OpenTelemetry: span da operação PostgreSQL SELECT
        with trace_db_operation("SELECT"), conn.cursor(
            cursor_factory=RealDictCursor
        ) as cur:
            cur.execute(
                """
                    SELECT id, name, email, cause, city, created_at
                    FROM ngos
                    ORDER BY id DESC
                    """
            )

            ngos = cur.fetchall()

        log.info(
            "Consulta de ONGs realizada com sucesso"
        )

        return jsonify(ngos), 200

    except psycopg2.Error as exc:
        log.error("Erro ao buscar ONGs: %s", exc)

        return jsonify(
            {"error": "Erro interno"}
        ), 500

    finally:
        pool.putconn(conn)


if __name__ == "__main__":
    port = int(os.getenv("PORT", "8081"))

    # Bind on all interfaces is required for container networking.
    app.run(host="0.0.0.0", port=port)  # nosec B104