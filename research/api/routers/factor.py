from __future__ import annotations

from fastapi import APIRouter
from pydantic import BaseModel, Field

from research.factor import FactorSpec, compile_plan

router = APIRouter(prefix="/factor", tags=["factor"])


class FactorCompileIn(BaseModel):
    name: str
    inputs: list[str] = Field(default_factory=list)
    asof_ts: int = 0


@router.post("/compile")
def compile_factor(body: FactorCompileIn) -> dict:
    plan = compile_plan(
        FactorSpec(name=body.name, inputs=list(body.inputs), asof_ts=body.asof_ts)
    )
    return {"plan": plan, "engine": "research._engine (not linked in skeleton)"}
