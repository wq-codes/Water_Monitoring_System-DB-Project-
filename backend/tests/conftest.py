from unittest.mock import MagicMock

import pytest
from fastapi.testclient import TestClient

from app.config import Settings
from app.main import create_app


@pytest.fixture
def settings():
    return Settings(
        db_user="test",
        db_password="",
        app_env="test",
        jwt_secret="test-secret-0123456789-ABCDEFGHIJKLMNOPQRSTUVWXYZ",
        _env_file=None,
    )


@pytest.fixture
def client(settings):
    with TestClient(create_app(settings, database=MagicMock())) as client:
        yield client
