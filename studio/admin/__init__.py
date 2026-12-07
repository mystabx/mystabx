"""Studio-side admin directory used by the system-management UI.

Risk / compliance / stability stay as process-local precheck copies (no Guardian,
no CTP). Roles / menus / derived permissions read and write `platform.db` `sys_*`
tables. Users remain an in-process directory until auth login lands on the same DB.
"""
