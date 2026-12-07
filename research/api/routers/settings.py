from __future__ import annotations

from fastapi import APIRouter
from pydantic import BaseModel

from research.settings import SettingsClient

router = APIRouter(prefix="/settings", tags=["settings"])


class WorkspaceOut(BaseModel):
    data_root: str
    monitor_url: str
    studio_api_url: str


def _out(ws) -> WorkspaceOut:
    return WorkspaceOut(
        data_root=ws.data_root,
        monitor_url=ws.monitor_url,
        studio_api_url=ws.studio_api_url,
    )


@router.get("/workspace", response_model=WorkspaceOut)
def workspace() -> WorkspaceOut:
    return _out(SettingsClient().get())


@router.put("/workspace", response_model=WorkspaceOut)
def update_workspace(body: WorkspaceOut) -> WorkspaceOut:
    saved = SettingsClient().update(
        data_root=body.data_root,
        monitor_url=body.monitor_url,
        studio_api_url=body.studio_api_url,
    )
    return _out(saved)
