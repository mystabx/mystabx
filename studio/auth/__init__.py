"""Identity & RBAC client helpers (pre-check only; platform enforces)."""

from studio.auth.client import AuthClient, Principal

__all__ = ["AuthClient", "Principal"]
