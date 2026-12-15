import re
from pathlib import Path

from app.database import PROCEDURES
from app.main import create_app
from app.routers.catalog import RESOURCES

ROOT = Path(__file__).resolve().parents[2]


def test_every_existing_procedure_is_supported():
    sql_names = {path.stem for path in (ROOT / "database/procedures").glob("*.sql")}
    assert PROCEDURES == sql_names
    api_source = "\n".join(path.read_text() for path in (ROOT / "backend/app/routers").glob("*.py"))
    referenced = set(re.findall(r'"(sp_[a-z_]+)"', api_source))
    assert referenced == sql_names - {"sp_create_first_admin"}


def test_sql_has_requested_delimiters_and_no_comments():
    for path in (ROOT / "database").rglob("*.sql"):
        text = path.read_text()
        assert "$$" not in text, path
        assert not re.search(r"(?m)^\s*(--|#)|/\*", text), path
        if path.parent.name in {"procedures", "functions"}:
            assert "DELIMITER //" in text
            assert "END//" in text


def test_catalog_matches_existing_tables_and_columns():
    for resource in RESOURCES:
        sql = (ROOT / "database/tables" / f"{resource.table}.sql").read_text()
        for column in resource.columns.split(", "):
            assert re.search(
                rf"\b{column}\s+(?:BIGINT|INT|VARCHAR|CHAR|DECIMAL|DATETIME|DATE)", sql
            )
        if resource.create_model:
            sql = (ROOT / "database/procedures" / f"{resource.procedure}.sql").read_text()
            parameters = re.findall(r"IN p_(\w+)", sql)
            assert parameters == list(resource.create_model.model_fields)


def test_openapi_has_unique_operations_and_no_setup_route(client):
    schema = client.get("/openapi.json").json()
    operation_ids = [
        operation["operationId"] for path in schema["paths"].values() for operation in path.values()
    ]
    assert len(operation_ids) == len(set(operation_ids))
    assert "/api/v1/auth/login" in schema["paths"]
    assert "/api/v1/reports/consumer-bills" in schema["paths"]
    assert not any("admin" in path or "setup" in path for path in schema["paths"])


def test_production_hides_api_docs(settings):
    app = create_app(settings.model_copy(update={"app_env": "production"}))
    assert app.docs_url is None
    assert app.openapi_url is None
