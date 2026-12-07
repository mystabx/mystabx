from __future__ import annotations

from dataclasses import dataclass, field


@dataclass(slots=True)
class ExperimentRecord:
    experiment_id: str
    data_snapshot_id: str
    code_hash: str = ""
    engine_version: str = "0.0.0-skeleton"


@dataclass(slots=True)
class ExperimentStore:
    _items: dict[str, ExperimentRecord] = field(default_factory=dict)

    def put(self, record: ExperimentRecord) -> None:
        self._items[record.experiment_id] = record

    def get(self, experiment_id: str) -> ExperimentRecord | None:
        return self._items.get(experiment_id)
