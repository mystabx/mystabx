from __future__ import annotations

from dataclasses import dataclass, field


@dataclass(slots=True)
class WorkspaceSettings:
    data_root: str = "./data"
    monitor_url: str = "http://127.0.0.1:8787"
    studio_api_url: str = "http://127.0.0.1:8000"


_workspace = WorkspaceSettings()


@dataclass(slots=True)
class SettingsClient:
    """Process-local workspace settings. GET and PUT share one instance."""

    workspace: WorkspaceSettings = field(default_factory=lambda: _workspace)

    def get(self) -> WorkspaceSettings:
        return _workspace

    def update(self, *, data_root: str, monitor_url: str, studio_api_url: str) -> WorkspaceSettings:
        _workspace.data_root = data_root.strip() or _workspace.data_root
        _workspace.monitor_url = monitor_url.strip() or _workspace.monitor_url
        _workspace.studio_api_url = studio_api_url.strip() or _workspace.studio_api_url
        return _workspace
