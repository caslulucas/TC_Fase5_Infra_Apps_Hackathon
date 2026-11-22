import importlib.util
import sys
from pathlib import Path
from unittest.mock import MagicMock, patch

import pytest
from botocore.exceptions import ClientError

APP_PATH = Path(__file__).resolve().parents[1] / "app.py"


@pytest.fixture
def volunteer_app(monkeypatch):
    monkeypatch.setenv("AWS_REGION", "us-east-1")
    monkeypatch.setenv(
        "AWS_DYNAMODB_TABLE",
        "SolidaryTechVolunteers",
    )
    monkeypatch.setenv(
        "AWS_DYNAMODB_ENDPOINT",
        "http://localhost:8000",
    )

    mock_dynamodb = MagicMock()
    mock_table = MagicMock()
    mock_dynamodb.Table.return_value = mock_table

    with patch(
        "boto3.resource",
        return_value=mock_dynamodb,
    ):
        spec = importlib.util.spec_from_file_location(
            "volunteer_service_app",
            APP_PATH,
        )
        module = importlib.util.module_from_spec(spec)
        sys.modules["volunteer_service_app"] = module
        spec.loader.exec_module(module)

    module.table = mock_table
    module.app.config.update(TESTING=True)

    yield module, mock_table

    sys.modules.pop("volunteer_service_app", None)


def test_liveness(volunteer_app):
    module, _ = volunteer_app

    client = module.app.test_client()
    response = client.get("/health/live")

    assert response.status_code == 200
    assert response.get_json() == {
        "status": "ok",
        "service": "volunteer-service",
    }


def test_register_volunteer_rejects_missing_fields(volunteer_app):
    module, _ = volunteer_app

    client = module.app.test_client()

    response = client.post(
        "/volunteers",
        json={
            "name": "Lucas",
            "email": "lucas@example.org",
        },
    )

    assert response.status_code == 400
    assert response.get_json()["error"] == "Campos obrigatórios ausentes"


def test_register_volunteer_rejects_empty_name(volunteer_app):
    module, _ = volunteer_app

    client = module.app.test_client()

    response = client.post(
        "/volunteers",
        json={
            "name": "   ",
            "email": "lucas@example.org",
            "ngo_id": 1,
        },
    )

    assert response.status_code == 400
    assert (
        response.get_json()["error"]
        == "Nome e e-mail são obrigatórios"
    )


def test_register_volunteer_rejects_non_integer_ngo_id(volunteer_app):
    module, _ = volunteer_app

    client = module.app.test_client()

    response = client.post(
        "/volunteers",
        json={
            "name": "Lucas",
            "email": "lucas@example.org",
            "ngo_id": "invalid",
        },
    )

    assert response.status_code == 400
    assert (
        response.get_json()["error"]
        == "ngo_id deve ser um número inteiro"
    )


def test_register_volunteer_rejects_non_positive_ngo_id(volunteer_app):
    module, _ = volunteer_app

    client = module.app.test_client()

    response = client.post(
        "/volunteers",
        json={
            "name": "Lucas",
            "email": "lucas@example.org",
            "ngo_id": 0,
        },
    )

    assert response.status_code == 400
    assert (
        response.get_json()["error"]
        == "ngo_id deve ser maior que zero"
    )


def test_register_volunteer_success(volunteer_app):
    module, mock_table = volunteer_app

    client = module.app.test_client()

    with patch.object(
        module.uuid,
        "uuid4",
        return_value="test-volunteer-id",
    ):
        response = client.post(
            "/volunteers",
            json={
                "name": "Lucas",
                "email": "lucas@example.org",
                "ngo_id": 1,
            },
        )

    assert response.status_code == 201

    body = response.get_json()

    assert body["volunteer_id"] == "test-volunteer-id"
    assert body["name"] == "Lucas"
    assert body["email"] == "lucas@example.org"
    assert body["ngo_id"] == 1

    mock_table.put_item.assert_called_once()

    saved_item = mock_table.put_item.call_args.kwargs["Item"]

    assert saved_item["volunteer_id"] == "test-volunteer-id"
    assert saved_item["ngo_id"] == 1


def test_register_volunteer_returns_500_when_dynamodb_fails(
    volunteer_app,
):
    module, mock_table = volunteer_app

    mock_table.put_item.side_effect = ClientError(
        {
            "Error": {
                "Code": "500",
                "Message": "DynamoDB unavailable",
            }
        },
        "Operation",
    )

    client = module.app.test_client()

    response = client.post(
        "/volunteers",
        json={
            "name": "Lucas",
            "email": "lucas@example.org",
            "ngo_id": 1,
        },
    )

    assert response.status_code == 500
    assert (
        response.get_json()["error"]
        == "Erro interno ao processar dados"
    )


def test_get_volunteers_by_ngo_success(volunteer_app):
    module, mock_table = volunteer_app

    mock_table.query.return_value = {
        "Items": [
            {
                "volunteer_id": "volunteer-1",
                "name": "Lucas",
                "email": "lucas@example.org",
                "ngo_id": 1,
                "registered_at": 1234567890,
            }
        ]
    }

    client = module.app.test_client()
    response = client.get("/volunteers/1")

    assert response.status_code == 200

    body = response.get_json()

    assert len(body) == 1
    assert body[0]["volunteer_id"] == "volunteer-1"
    assert body[0]["ngo_id"] == 1

    mock_table.query.assert_called_once()

    query_kwargs = mock_table.query.call_args.kwargs

    assert query_kwargs["IndexName"] == "ngo_id-index"


def test_get_volunteers_by_ngo_returns_500_on_failure(volunteer_app):
    module, mock_table = volunteer_app

    mock_table.query.side_effect = ClientError(
        {
            "Error": {
                "Code": "500",
                "Message": "DynamoDB unavailable",
            }
        },
        "Operation",
    )

    client = module.app.test_client()
    response = client.get("/volunteers/1")

    assert response.status_code == 500
    assert response.get_json()["error"] == "Erro interno"


def test_readiness_success(volunteer_app):
    module, mock_table = volunteer_app

    client = module.app.test_client()
    response = client.get("/health/ready")

    assert response.status_code == 200
    assert response.get_json()["status"] == "ready"
    assert response.get_json()["dynamodb"] == "ok"

    mock_table.load.assert_called_once()


def test_readiness_returns_503_when_dynamodb_is_unavailable(
    volunteer_app,
):
    module, mock_table = volunteer_app

    mock_table.load.side_effect = ClientError(
        {
            "Error": {
                "Code": "500",
                "Message": "DynamoDB unavailable",
            }
        },
        "Operation",
    )

    client = module.app.test_client()
    response = client.get("/health/ready")

    assert response.status_code == 503
    assert response.get_json()["status"] == "not_ready"
    assert response.get_json()["dynamodb"] == "unavailable"
