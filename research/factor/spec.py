from __future__ import annotations

from dataclasses import dataclass, field


@dataclass(slots=True)
class FactorSpec:
    name: str
    inputs: list[str] = field(default_factory=list)
    asof_ts: int = 0


def compile_plan(spec: FactorSpec) -> dict:
    """Compile a Python factor declaration into a plan dict for platform/engine."""
    return {
        "name": spec.name,
        "inputs": list(spec.inputs),
        "asof_ts": spec.asof_ts,
    }
