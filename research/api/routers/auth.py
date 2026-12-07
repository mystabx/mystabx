from __future__ import annotations

from fastapi import APIRouter
from pydantic import BaseModel, Field

from research.auth import AuthClient

router = APIRouter(prefix="/auth", tags=["auth"])


class PrincipalOut(BaseModel):
    actor: str
    roles: list[str] = Field(default_factory=list)


class CanQuery(BaseModel):
    action: str
    resource: str = "*"


@router.get("/me", response_model=PrincipalOut)
def me() -> PrincipalOut:
    principal = AuthClient().current()
    return PrincipalOut(actor=principal.actor, roles=list(principal.roles))


@router.post("/can")
def can(body: CanQuery) -> dict:
    return {
        "action": body.action,
        "resource": body.resource,
        "allowed": AuthClient().can(body.action, body.resource),
    }
