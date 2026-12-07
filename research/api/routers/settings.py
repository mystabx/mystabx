from __future__ import annotations

from fastapi import APIRouter
from pydantic import BaseModel

from research.settings import SettingsClient

router = APIRouter(prefix="/settings", tags=["settings"])


class WorkspaceOut(BaseModel):
    data_root: str
    monitor_url: str
    research_api_url: str


@router.get("/workspace", response_model=WorkspaceOut)
def workspace() -> WorkspaceOut:
    ws = SettingsClient().get()
    return WorkspaceOut(
        data_root=ws.data_root,
        monitor_url=ws.monitor_url,
        research_api_url=ws.research_api_url,
    )
