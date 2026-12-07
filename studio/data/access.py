from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path


@dataclass(slots=True)
class DataAccess:
    root: Path = Path("./data")

    def history_exists(self, symbol: str) -> bool:
        # R8: never invent continuous series when files are missing.
        path = self.root / "history" / symbol
        return path.exists()
