from __future__ import annotations

from dataclasses import dataclass, field


@dataclass(slots=True)
class WorkspaceSettings:
    data_root: str = "./data"
    monitor_url: str = "http://127.0.0.1:8787"
    research_api_url: str = "http://127.0.0.1:8000"


@dataclass(slots=True)
class SettingsClient:
    workspace: WorkspaceSettings = field(default_factory=WorkspaceSettings)

    def get(self) -> WorkspaceSettings:
        return self.workspace
