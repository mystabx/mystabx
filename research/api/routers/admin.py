from __future__ import annotations

from fastapi import APIRouter, HTTPException, Query
from pydantic import BaseModel, Field

from research.admin.ops import (
    compliance_snapshot,
    get_risk,
    get_stability,
    set_stability,
    update_risk,
)
from research.admin.users import delete_user, query_users, upsert_user

router = APIRouter(prefix="/admin", tags=["admin"])


class UserIn(BaseModel):
    id: str = ""
    username: str
    display_name: str
    email: str = ""
    status: str = "active"
    role_ids: list[str] = Field(default_factory=list)
    mode: str = "institution"
    last_login_at: str | None = None


class UserOut(BaseModel):
    id: str
    username: str
    display_name: str
    email: str
    status: str
    role_ids: list[str]
    mode: str
    last_login_at: str | None = None


class UserListOut(BaseModel):
    items: list[UserOut]


class RiskIn(BaseModel):
    max_order_volume: int = Field(ge=1)
    max_daily_loss: float = Field(ge=0)
    on_disconnect: str


class RiskOut(BaseModel):
    max_order_volume: int
    max_daily_loss: float
    on_disconnect: str
    authority: str


class ComplianceEvent(BaseModel):
    trace_id: str
    time: str
    actor: str
    action: str
    target: str
    result: str
    detail: str


class ComplianceOut(BaseModel):
    channel: str
    ctp_direct: bool
    connected: bool
    order_count: int
    cancel_count: int
    unsupported: list[str]
    events: list[ComplianceEvent]


class StabilityIn(BaseModel):
    action: str


class StabilityOut(BaseModel):
    running: bool
    phase: str
    sampled: int
    note: str


@router.get("/users", response_model=UserListOut)
def list_users(
    q: str = Query(default=""),
    mode: str = Query(default=""),
) -> UserListOut:
    return UserListOut(items=[UserOut(**row) for row in query_users(q, mode)])


@router.post("/users", response_model=UserOut)
def save_user(body: UserIn) -> UserOut:
    try:
        saved = upsert_user(body.model_dump())
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return UserOut(**saved)


@router.delete("/users/{user_id}")
def remove_user(user_id: str) -> dict:
    result = delete_user(user_id)
    if result == "protected":
        raise HTTPException(status_code=403, detail="local owner cannot be deleted")
    if result == "missing":
        raise HTTPException(status_code=404, detail="user not found")
    return {"ok": True}


@router.get("/risk", response_model=RiskOut)
def read_risk() -> RiskOut:
    return RiskOut(**get_risk())


@router.put("/risk", response_model=RiskOut)
def write_risk(body: RiskIn) -> RiskOut:
    try:
        saved = update_risk(
            max_order_volume=body.max_order_volume,
            max_daily_loss=body.max_daily_loss,
            on_disconnect=body.on_disconnect,
        )
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return RiskOut(**saved)


@router.get("/compliance", response_model=ComplianceOut)
def read_compliance(trace_id: str = Query(default="")) -> ComplianceOut:
    return ComplianceOut(**compliance_snapshot(trace_id))


@router.get("/stability", response_model=StabilityOut)
def read_stability() -> StabilityOut:
    return StabilityOut(**get_stability())


@router.post("/stability", response_model=StabilityOut)
def write_stability(body: StabilityIn) -> StabilityOut:
    try:
        saved = set_stability(body.action)
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return StabilityOut(**saved)
