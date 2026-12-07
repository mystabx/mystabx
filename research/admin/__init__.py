"""Studio-side admin directory used by the system-management UI.

Authoritative RBAC and Guardian limits stay in platform/. This package is the
HTTP query surface the Vue shell calls; it does not open CTP or platform.db.
"""
