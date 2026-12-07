from __future__ import annotations

from fastapi import APIRouter

from studio import __version__

router = APIRouter(tags=["health"])


@router.get("/health")
def health() -> dict:
    return {
        "status": "ok",
        "service": "mystabx-studio-api",
        "version": __version__,
    }
