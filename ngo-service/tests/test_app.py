import importlib.util
import sys
from pathlib import Path
from unittest.mock import MagicMock, patch

import psycopg2
import pytest

APP_PATH = Path(__file__).resolve().parents[1] / "app.py"


@pytest.fixture
def ngo_app(monkeypatch):
    monkeypatch.setenv(
        "DATABASE_URL",
        "postgres://test:test@localhost:5432/ngo_test",
    )

    mock_pool = MagicMock()

    with patch(
        "psycopg2.pool.SimpleConnectionPool",
        return_value=mock_pool,
    ):
        spec = importlib.util.spec_from_file_location(
            "ngo_service_app",
            APP_PATH,
        )
        module = importlib.util.module_from_spec(spec)
        sys.modules["ngo_service_app"] = module
        spec.loader.exec_module(module)

    module.pool = mock_pool
    module.app.config.update(TESTING=True)

    yield module, mock_pool

    sys.modules.pop("ngo_service_app", None)


def test_liveness(ngo_app):
    module, _ = ngo_app

    client = module.app.test_client()
    response = client.get("/health/live")

    assert response.status_code == 200
    assert response.get_json() == {
        "status": "ok",
        "service": "ngo-service",
    }


def test_create_ngo_rejects_missing_fields(ngo_app):
    module, _ = ngo_app

    client = module.app.test_client()

    response = client.post(
        "/ngos",
        json={
            "name": "ONG Teste",
            "email": "teste@example.org",
        },
    )

    assert response.status_code == 400
    assert response.get_json()["error"] == "Campos obrigatórios ausentes"


def test_create_ngo_rejects_empty_fields(ngo_app):
    module, _ = ngo_app

    client = module.app.test_client()

    response = client.post(
        "/ngos",
        json={
            "name": "   ",
            "email": "teste@example.org",
            "cause": "Educação",
            "city": "Curitiba",
        },
    )

    assert response.status_code == 400
    assert (
        response.get_json()["error"]
        == "Campos obrigatórios não podem ser vazios"
    )


def test_create_ngo_rejects_invalid_email(ngo_app):
    module, _ = ngo_app

    client = module.app.test_client()

    response = client.post(
        "/ngos",
        json={
            "name": "ONG Teste",
            "email": "email-invalido",
            "cause": "Educação",
            "city": "Curitiba",
        },
    )

    assert response.status_code == 400
    assert response.get_json()["error"] == "E-mail inválido"


def test_create_ngo_success(ngo_app):
    module, mock_pool = ngo_app

    conn = MagicMock()
    cursor = MagicMock()

    mock_pool.getconn.return_value = conn
    conn.cursor.return_value.__enter__.return_value = cursor

    cursor.fetchone.return_value = {
        "id": 1,
        "name": "ONG Teste",
        "email": "teste@example.org",
        "cause": "Educação",
        "city": "Curitiba",
        "created_at": "2026-11-20T12:00:00Z",
    }

    client = module.app.test_client()

    response = client.post(
        "/ngos",
        json={
            "name": "ONG Teste",
            "email": "TESTE@EXAMPLE.ORG",
            "cause": "Educação",
            "city": "Curitiba",
        },
    )

    assert response.status_code == 201
    assert response.get_json()["id"] == 1
    assert response.get_json()["email"] == "teste@example.org"

    conn.commit.assert_called_once()
    mock_pool.putconn.assert_called_once_with(conn)


def test_create_ngo_duplicate_email(ngo_app):
    module, mock_pool = ngo_app

    conn = MagicMock()
    cursor = MagicMock()

    mock_pool.getconn.return_value = conn
    conn.cursor.return_value.__enter__.return_value = cursor

    cursor.execute.side_effect = psycopg2.IntegrityError()

    client = module.app.test_client()

    response = client.post(
        "/ngos",
        json={
            "name": "ONG Teste",
            "email": "teste@example.org",
            "cause": "Educação",
            "city": "Curitiba",
        },
    )

    assert response.status_code == 409
    assert response.get_json()["error"] == "E-mail já cadastrado"

    conn.rollback.assert_called_once()
    mock_pool.putconn.assert_called_once_with(conn)


def test_get_ngos_success(ngo_app):
    module, mock_pool = ngo_app

    conn = MagicMock()
    cursor = MagicMock()

    mock_pool.getconn.return_value = conn
    conn.cursor.return_value.__enter__.return_value = cursor

    cursor.fetchall.return_value = [
        {
            "id": 1,
            "name": "ONG Teste",
            "email": "teste@example.org",
            "cause": "Educação",
            "city": "Curitiba",
            "created_at": "2026-11-20T12:00:00Z",
        }
    ]

    client = module.app.test_client()
    response = client.get("/ngos")

    assert response.status_code == 200

    body = response.get_json()

    assert len(body) == 1
    assert body[0]["id"] == 1
    assert body[0]["name"] == "ONG Teste"

    mock_pool.putconn.assert_called_once_with(conn)


def test_readiness_success(ngo_app):
    module, mock_pool = ngo_app

    conn = MagicMock()
    cursor = MagicMock()

    mock_pool.getconn.return_value = conn
    conn.cursor.return_value.__enter__.return_value = cursor

    client = module.app.test_client()
    response = client.get("/health/ready")

    assert response.status_code == 200
    assert response.get_json()["status"] == "ready"
    assert response.get_json()["postgresql"] == "ok"

    cursor.execute.assert_called_once_with("SELECT 1")
    mock_pool.putconn.assert_called_once_with(conn)


def test_readiness_returns_503_when_database_is_unavailable(ngo_app):
    module, mock_pool = ngo_app

    mock_pool.getconn.side_effect = psycopg2.OperationalError(
        "database unavailable"
    )

    client = module.app.test_client()
    response = client.get("/health/ready")

    assert response.status_code == 503
    assert response.get_json()["status"] == "not_ready"
    assert response.get_json()["postgresql"] == "unavailable"
