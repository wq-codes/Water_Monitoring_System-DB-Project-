from contextlib import contextmanager
from unittest.mock import MagicMock

import pytest
from mysql.connector import Error as MySQLError

from app.database import Database, Session
from app.errors import DomainError


class Cursor:
    def __init__(self, result_sets):
        self.result_sets = iter(result_sets)
        self.rows = next(self.result_sets)
        self.with_rows = self.rows is not None
        self.drained = False

    def __enter__(self):
        return self

    def __exit__(self, *args):
        return False

    def execute(self, sql, params):
        self.sql = sql
        self.params = params

    def fetchall(self):
        return self.rows

    def nextset(self):
        try:
            self.rows = next(self.result_sets)
            self.with_rows = self.rows is not None
            return True
        except StopIteration:
            self.drained = True
            return None


class Connection:
    def __init__(self, result_sets):
        self.test_cursor = Cursor(result_sets)
        self.committed = self.rolled_back = self.closed = False

    def cursor(self, **kwargs):
        return self.test_cursor

    def start_transaction(self, **kwargs):
        pass

    def commit(self):
        self.committed = True

    def rollback(self):
        self.rolled_back = True

    def close(self):
        self.closed = True


def test_call_binds_values_and_drains_all_result_sets():
    malicious = "'); DROP TABLE SystemUser; --"
    connection = Connection([[{"water_source_id": 1}], None])
    session = Session(connection)
    assert session.call("sp_add_water_source", (malicious, "River", None)) == [
        {"water_source_id": 1}
    ]
    assert malicious not in connection.test_cursor.sql
    assert connection.test_cursor.params[0] == malicious
    assert connection.test_cursor.drained
    with pytest.raises(ValueError):
        session.call("sp_add_water_source; DROP TABLE SystemUser")


@pytest.mark.parametrize(
    ("message", "status"),
    [
        ("Alert not found", 404),
        ("The billing period overlaps an existing bill", 409),
        ("Reading does not fit the meter reading order", 422),
    ],
)
def test_procedure_messages_are_errors_and_rollback(settings, message, status):
    connection = Connection([[{"result": message}], None])
    database = Database(settings)
    database.connect = lambda: connection
    with pytest.raises(DomainError) as caught, database.session() as session:
        session.call("sp_add_meter_reading", (1, 2, None))
    assert caught.value.status_code == status
    assert connection.rolled_back and connection.closed and not connection.committed


def test_success_commits_and_closes(settings):
    connection = Connection([[{"result": "Alert status updated"}], None])
    database = Database(settings)
    database.connect = lambda: connection
    with database.session() as session:
        session.call("sp_update_alert_status", (1, "Resolved"))
    assert connection.committed and connection.closed and not connection.rolled_back


def test_database_details_are_not_exposed(client):
    @contextmanager
    def fail():
        raise MySQLError("secret password and SQL internals", errno=1045)
        yield

    client.app.state.database.session = fail
    response = client.get("/health/ready")
    assert response.status_code == 503
    assert "secret password" not in response.text


def test_commit_failure_is_not_reported_as_success(client):
    @contextmanager
    def fail_on_commit():
        session = MagicMock()
        session.call.return_value = [{"user_id": 1, "consumer_id": 1}]
        yield session
        raise MySQLError("Commit failed", errno=1213)

    client.app.state.database.session = fail_on_commit
    response = client.post(
        "/api/v1/auth/register",
        json={
            "username": "commit_test",
            "email": "commit@example.com",
            "password": "A strong password 123!",
            "consumer_name": "Commit Test",
            "service_address": "Main Road",
        },
    )
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "concurrent_change"
