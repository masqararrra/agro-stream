from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.api.endpoints import router as api_router
from app.api.auth import router as auth_router
from app.api.admin import router as admin_router
from app.core.config import settings
from app.db.session import init_db

def get_application() -> FastAPI:
    application = FastAPI(
        title=settings.PROJECT_NAME,
        version=settings.VERSION,
        openapi_url=f"{settings.API_V1_STR}/openapi.json"
    )

    application.add_middleware(
        CORSMiddleware,
        allow_origins=settings.CORS_ORIGINS,
        allow_credentials=True,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    application.include_router(auth_router, prefix=f"{settings.API_V1_STR}/auth", tags=["auth"])
    application.include_router(api_router, prefix=settings.API_V1_STR)
    application.include_router(admin_router, prefix=f"{settings.API_V1_STR}/admin", tags=["admin"])

    @application.on_event("startup")
    async def startup_event():
        init_db()
        from app.services.monitor import start_monitoring
        start_monitoring()

    @application.get("/")
    def root():
        return {
            "status": "operational", 
            "version": settings.VERSION,
            "docs": "/docs"
        }

    return application

app = get_application()
