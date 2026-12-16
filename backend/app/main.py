from uuid import uuid4

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware

from app.config import Settings, get_settings
from app.database import Database
from app.errors import install_error_handlers
from app.routers import auth, billing, catalog, dashboard, monitoring, operations, reports


def create_app(settings: Settings | None = None, database: Database | None = None) -> FastAPI:
    settings = settings or get_settings()
    app = FastAPI(
        title="Water Monitoring API",
        version="1.0.0",
        description=(
            "Backend for the existing water_monitoring MySQL database. "
            "Writes and six reports call existing stored procedures directly. "
            "All timestamps use UTC, whole seconds; decimal values are returned as strings. "
            "Consumer access is restricted to the signed-in consumer's records."
        ),
        docs_url="/docs" if settings.app_env != "production" else None,
        redoc_url="/redoc" if settings.app_env != "production" else None,
        openapi_url="/openapi.json" if settings.app_env != "production" else None,
    )
    app.state.settings = settings
    app.state.database = database or Database(settings)
    install_error_handlers(app)
    app.add_middleware(
        CORSMiddleware,
        allow_origins=settings.cors_origins,
        allow_credentials=False,
        allow_methods=["GET", "POST", "PUT", "PATCH", "OPTIONS"],
        allow_headers=["Authorization", "Content-Type"],
        expose_headers=["X-Request-ID"],
    )

    @app.middleware("http")
    async def request_metadata(request: Request, call_next):
        request.state.request_id = uuid4().hex
        response = await call_next(request)
        response.headers["X-Request-ID"] = request.state.request_id
        response.headers["X-Content-Type-Options"] = "nosniff"
        response.headers["Cache-Control"] = "no-store"
        return response

    @app.get("/health/live", tags=["Health"])
    def live():
        return {"status": "ok"}

    @app.get("/health/ready", tags=["Health"])
    def ready():
        with app.state.database.session() as session:
            session.one("SELECT 1 AS healthy")
            session.query("SELECT role_name FROM Role LIMIT 1")
        return {"status": "ok", "database": "connected"}

    for router in (
        auth.router,
        dashboard.router,
        catalog.router,
        monitoring.router,
        operations.router,
        billing.router,
        reports.router,
    ):
        app.include_router(router, prefix="/api/v1")
    return app
