import logging

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from mysql.connector import Error as MySQLError
from starlette.exceptions import HTTPException

logger = logging.getLogger(__name__)


class DomainError(Exception):
    def __init__(self, message: str, status_code: int = 422, code: str = "business_rule"):
        self.message = message
        self.status_code = status_code
        self.code = code


def error_response(request: Request, status: int, code: str, message: str, **extra) -> JSONResponse:
    return JSONResponse(
        status_code=status,
        content={
            "error": {"code": code, "message": message, **extra},
            "request_id": getattr(request.state, "request_id", None),
        },
    )


def install_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(DomainError)
    async def domain_error(request: Request, exc: DomainError):
        return error_response(request, exc.status_code, exc.code, exc.message)

    @app.exception_handler(RequestValidationError)
    async def validation_error(request: Request, exc: RequestValidationError):
        details = [
            {"location": list(item["loc"]), "message": item["msg"], "type": item["type"]}
            for item in exc.errors()
        ]
        return error_response(request, 422, "validation_error", "Invalid request", details=details)

    @app.exception_handler(HTTPException)
    async def http_error(request: Request, exc: HTTPException):
        response = error_response(request, exc.status_code, "http_error", str(exc.detail))
        if exc.headers:
            response.headers.update(exc.headers)
        return response

    @app.exception_handler(MySQLError)
    async def database_error(request: Request, exc: MySQLError):
        if exc.errno == 1062:
            return error_response(request, 409, "duplicate_record", "This record already exists")
        if exc.errno in {1451, 1452}:
            return error_response(
                request, 409, "related_record", "A related record is missing or in use"
            )
        if exc.errno in {1048, 1264, 1292, 1406, 3819, 4025}:
            return error_response(
                request, 422, "database_constraint", "The values violate a database constraint"
            )
        if exc.errno in {1205, 1213}:
            return error_response(
                request, 409, "concurrent_change", "A concurrent change occurred; retry the request"
            )
        logger.error(
            "Database request failed: errno=%s request_id=%s", exc.errno, request.state.request_id
        )
        return error_response(
            request,
            503,
            "database_unavailable",
            "The database is unavailable or not configured correctly",
        )

    @app.exception_handler(Exception)
    async def unexpected_error(request: Request, exc: Exception):
        logger.error(
            "Unhandled request error: type=%s request_id=%s",
            type(exc).__name__,
            request.state.request_id,
        )
        return error_response(request, 500, "internal_error", "An unexpected server error occurred")
