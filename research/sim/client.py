from __future__ import annotations

from dataclasses import dataclass

import httpx


@dataclass(slots=True)
class SimClient:
    monitor_url: str = "http://127.0.0.1:8787"

    def snapshot(self) -> dict:
        """Read-only snapshot via Monitor — never talk to CTP directly."""
        try:
            response = httpx.get(f"{self.monitor_url.rstrip('/')}/v1/snapshot", timeout=2.0)
            response.raise_for_status()
            return response.json()
        except httpx.HTTPError:
            return {"status": "unavailable", "monitor_url": self.monitor_url}
