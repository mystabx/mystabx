from __future__ import annotations

from fastapi import APIRouter, HTTPException, Query
from pydantic import BaseModel, Field

from studio.admin.ops import (
    compliance_snapshot,
    get_risk,
    get_stability,
    set_stability,
    update_risk,
)
from studio.admin.rbac import (
    delete_menu,
    delete_role,
    query_menus,
    query_permissions,
    query_roles,
    update_permission,
    upsert_menu,
    upsert_role,
)
from studio.admin.users import delete_user, query_users, upsert_user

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


class RoleIn(BaseModel):
    id: str = ""
    code: str
    name: str
    description: str = ""
    data_scope: str = "self"
    menu_ids: list[str] = Field(default_factory=list)


class RoleOut(BaseModel):
    id: str
    code: str
    name: str
    description: str
    data_scope: str
    menu_ids: list[str]
    user_ids: list[str]
    permission_codes: list[str]
    builtin: bool = False


class RoleListOut(BaseModel):
    items: list[RoleOut]


class MenuIn(BaseModel):
    id: str = ""
    parent_id: str | None = None
    code: str
    name: str
    menu_type: str = "menu"
    path: str = ""
    component: str = ""
    permission: str = ""
    icon: str = ""
    sort_order: int = 0
    is_visible: bool = True
    status: str = "active"


class MenuOut(BaseModel):
    id: str
    parent_id: str | None = None
    code: str
    name: str
    menu_type: str
    path: str
    component: str
    permission: str
    icon: str
    sort_order: int
    is_visible: bool
    status: str


class MenuListOut(BaseModel):
    items: list[MenuOut]


class PermissionIn(BaseModel):
    id: str
    code: str
    name: str = ""
    enabled: bool = True


class PermissionOut(BaseModel):
    id: str
    code: str
    name: str
    module: str
    menu_id: str
    menu_code: str
    menu_path: str
    enabled: bool
    description: str


class PermissionListOut(BaseModel):
    items: list[PermissionOut]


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


@router.get("/roles", response_model=RoleListOut)
def list_roles(
    q: str = Query(default=""),
    data_scope: str = Query(default=""),
) -> RoleListOut:
    return RoleListOut(items=[RoleOut(**row) for row in query_roles(q, data_scope)])


@router.post("/roles", response_model=RoleOut)
def save_role(body: RoleIn) -> RoleOut:
    try:
        saved = upsert_role(body.model_dump())
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return RoleOut(**saved)


@router.delete("/roles/{role_id}")
def remove_role(role_id: str) -> dict:
    result = delete_role(role_id)
    if result == "protected":
        raise HTTPException(status_code=403, detail="builtin role cannot be deleted")
    if result == "missing":
        raise HTTPException(status_code=404, detail="role not found")
    return {"ok": True}


@router.get("/menus", response_model=MenuListOut)
def list_menus(q: str = Query(default="")) -> MenuListOut:
    return MenuListOut(items=[MenuOut(**row) for row in query_menus(q)])


@router.post("/menus", response_model=MenuOut)
def save_menu(body: MenuIn) -> MenuOut:
    try:
        saved = upsert_menu(body.model_dump())
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return MenuOut(**saved)


@router.delete("/menus/{menu_id}")
def remove_menu(menu_id: str) -> dict:
    result = delete_menu(menu_id)
    if result == "missing":
        raise HTTPException(status_code=404, detail="menu not found")
    return {"ok": True}


@router.get("/permissions", response_model=PermissionListOut)
def list_permissions(
    q: str = Query(default=""),
    module: str = Query(default=""),
) -> PermissionListOut:
    return PermissionListOut(items=[PermissionOut(**row) for row in query_permissions(q, module)])


@router.post("/permissions", response_model=PermissionOut)
def save_permission(body: PermissionIn) -> PermissionOut:
    try:
        saved = update_permission(body.model_dump())
    except ValueError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    return PermissionOut(**saved)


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
