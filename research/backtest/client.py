from __future__ import annotations

from dataclasses import dataclass


@dataclass(slots=True)
class BacktestJob:
    strategy_id: str
    data_snapshot_id: str


@dataclass(slots=True)
class BacktestClient:
    def submit(self, job: BacktestJob) -> dict:
        if not job.data_snapshot_id:
            return {"accepted": False, "message": "data_snapshot_id required"}
        return {
            "accepted": True,
            "strategy_id": job.strategy_id,
            "message": "skeleton queued",
        }
