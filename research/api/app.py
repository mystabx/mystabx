from __future__ import annotations

import uvicorn
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from research import __version__
from research.api.routers import admin, auth, factor, health, settings

app = FastAPI(
    title="mystabx research API",
    version=__version__,
    description=(
        "Python research HTTP surface. "
        "Does not hold order authority; does not connect to CTP."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://127.0.0.1:5173",
        "http://localhost:5173",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health.router)
app.include_router(auth.router, prefix="/v1")
app.include_router(settings.router, prefix="/v1")
app.include_router(factor.router, prefix="/v1")
app.include_router(admin.router, prefix="/v1")


def main() -> None:
    # Bind localhost only by default (same posture as Monitor).
    uvicorn.run(
        "research.api.app:app",
        host="127.0.0.1",
        port=8000,
        reload=False,
    )


if __name__ == "__main__":
    main()
