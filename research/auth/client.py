from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True, slots=True)
class Principal:
    actor: str
    roles: tuple[str, ...] = ()


class AuthClient:
    """Local stub for identity pre-check. Server-side enforcement is in platform Monitor."""

    def current(self) -> Principal:
        return Principal(actor="local-dev", roles=("researcher",))

    def can(self, action: str, resource: str = "*") -> bool:
        _ = resource
        principal = self.current()
        if action.startswith("risk.write"):
            return "risk_admin" in principal.roles
        return "researcher" in principal.roles or "admin" in principal.roles
