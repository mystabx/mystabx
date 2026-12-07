import type {
  Permission, MenuNode, Role, SysUser, AuditLog, FieldDef, WatchRow,
} from '@/shared/types/admin'

export const DEMO_PASSWORD = 'mystabx'

export const permissions: Permission[] = [
  { id: 'p1', code: 'market:read', name: '查看行情', module: '行情', action: 'read', description: '读取合约行情与盯盘列表', enabled: true },
  { id: 'p2', code: 'studio:read', name: '查看研究', module: '研究', action: 'read', description: '读取因子、实验与报告', enabled: true },
  { id: 'p3', code: 'studio:write', name: '编辑研究', module: '研究', action: 'write', description: '创建/修改因子与实验', enabled: true },
  { id: 'p4', code: 'strategy:edit', name: '编辑策略', module: '策略', action: 'write', description: '编辑策略脚本与版本', enabled: true },
  { id: 'p5', code: 'backtest:run', name: '运行回测', module: '回测', action: 'execute', description: '提交历史回测任务', enabled: true },
  { id: 'p6', code: 'sim:trade', name: '仿真下单', module: '仿真', action: 'execute', description: '仿真账户发单（仍经 Guardian）', enabled: true },
  { id: 'p7', code: 'audit:read', name: '查看审计', module: '系统', action: 'read', description: '查询审计日志', enabled: true },
  { id: 'p8', code: 'rbac:admin', name: '权限管理', module: '系统', action: 'admin', description: '管理用户/角色/权限/菜单/字段', enabled: true },
  { id: 'p9', code: 'settings:write', name: '修改设置', module: '系统', action: 'write', description: '修改系统设置（需审计）', enabled: true },
]

export const menus: MenuNode[] = [
  { id: 'm1', parentId: null, title: '盯盘', path: '/watch', icon: 'eye', order: 10, visible: true, permissionCode: 'market:read' },
  { id: 'm2', parentId: null, title: '研究工作室', path: '/studio', icon: 'flask', order: 20, visible: true, permissionCode: 'studio:read' },
  { id: 'm3', parentId: null, title: '策略编辑', path: '/strategy', icon: 'code', order: 30, visible: true, permissionCode: 'strategy:edit' },
  { id: 'm4', parentId: null, title: '历史回测', path: '/backtest', icon: 'chart', order: 40, visible: true, permissionCode: 'backtest:run' },
  { id: 'm5', parentId: null, title: '仿真交易', path: '/sim', icon: 'bolt', order: 50, visible: true, permissionCode: 'sim:trade' },
  { id: 'm6', parentId: null, title: '系统管理', path: '/system', icon: 'gear', order: 90, visible: true, permissionCode: 'rbac:admin' },
  { id: 'm61', parentId: 'm6', title: '用户管理', path: '/system/users', icon: 'user', order: 1, visible: true, permissionCode: 'rbac:admin' },
  { id: 'm62', parentId: 'm6', title: '角色管理', path: '/system/roles', icon: 'shield', order: 2, visible: true, permissionCode: 'rbac:admin' },
  { id: 'm63', parentId: 'm6', title: '权限管理', path: '/system/permissions', icon: 'key', order: 3, visible: true, permissionCode: 'rbac:admin' },
  { id: 'm64', parentId: 'm6', title: '菜单管理', path: '/system/menus', icon: 'menu', order: 4, visible: true, permissionCode: 'rbac:admin' },
  { id: 'm65', parentId: 'm6', title: '审计日志', path: '/system/audit', icon: 'log', order: 5, visible: true, permissionCode: 'audit:read' },
  { id: 'm66', parentId: 'm6', title: '字段管理', path: '/system/fields', icon: 'fields', order: 6, visible: true, permissionCode: 'rbac:admin' },
]

export const users: SysUser[] = [
  { id: 'u1', username: 'owner', displayName: '本机 Owner', email: 'owner@localhost', status: 'active', roleIds: ['r1'], mode: 'solo', lastLoginAt: '2026-12-07 15:20:11' },
  { id: 'u2', username: 'analyst', displayName: '研究员 林清', email: 'linqing@example.com', status: 'active', roleIds: ['r2'], mode: 'institution', lastLoginAt: '2026-12-07 14:02:44' },
  { id: 'u3', username: 'trader', displayName: '交易员 周衡', email: 'zhouheng@example.com', status: 'active', roleIds: ['r3'], mode: 'institution', lastLoginAt: '2026-12-06 21:18:03' },
  { id: 'u4', username: 'risk', displayName: '风控 沈岚', email: 'shenlan@example.com', status: 'active', roleIds: ['r4'], mode: 'institution', lastLoginAt: '2026-12-07 09:41:27' },
  { id: 'u5', username: 'guest', displayName: '只读访客', email: 'guest@example.com', status: 'disabled', roleIds: ['r5'], mode: 'institution' },
  { id: 'u6', username: 'ops', displayName: '运维 何舟', email: 'hezhou@example.com', status: 'active', roleIds: ['r4'], mode: 'institution', lastLoginAt: '2026-12-05 18:11:02' },
  { id: 'u7', username: 'quant_a', displayName: '量化 陈启', email: 'chenqi@example.com', status: 'active', roleIds: ['r2'], mode: 'institution', lastLoginAt: '2026-12-07 08:22:19' },
  { id: 'u8', username: 'quant_b', displayName: '量化 陆远', email: 'luyuan@example.com', status: 'active', roleIds: ['r2'], mode: 'institution', lastLoginAt: '2026-12-06 16:40:55' },
  { id: 'u9', username: 'trader_b', displayName: '交易员 韩奕', email: 'hanyi@example.com', status: 'active', roleIds: ['r3'], mode: 'institution', lastLoginAt: '2026-12-07 10:05:33' },
  { id: 'u10', username: 'trader_c', displayName: '交易员 许宁', email: 'xuning@example.com', status: 'disabled', roleIds: ['r3'], mode: 'institution' },
  { id: 'u11', username: 'audit', displayName: '审计 纪岚', email: 'jilan@example.com', status: 'active', roleIds: ['r4'], mode: 'institution', lastLoginAt: '2026-12-04 12:18:47' },
  { id: 'u12', username: 'viewer', displayName: '观察员 白露', email: 'bailu@example.com', status: 'active', roleIds: ['r5'], mode: 'institution', lastLoginAt: '2026-12-03 09:01:12' },
  { id: 'u13', username: 'desk_a', displayName: '席位助理 宋柯', email: 'songke@example.com', status: 'active', roleIds: ['r5'], mode: 'institution', lastLoginAt: '2026-12-02 21:44:08' },
  { id: 'u14', username: 'desk_b', displayName: '席位助理 梁舟', email: 'liangzhou@example.com', status: 'active', roleIds: ['r5'], mode: 'institution', lastLoginAt: '2026-12-01 15:27:36' },
  { id: 'u15', username: 'temp', displayName: '临时账号', email: 'temp@example.com', status: 'disabled', roleIds: ['r5'], mode: 'institution' },
]

export const roles: Role[] = [
  { id: 'r1', code: 'solo_owner', name: '本机 Owner', scope: 'solo', description: '单用户默认角色：研究 + 仿真', permissionIds: ['p1','p2','p3','p4','p5','p6','p7','p8','p9'], menuIds: ['m1','m2','m3','m4','m5','m6','m61','m62','m63','m64','m65','m66'], userIds: ['u1'], builtin: true },
  { id: 'r2', code: 'analyst', name: '研究员', scope: 'institution', description: '因子/实验/回测，不可发单', permissionIds: ['p1','p2','p3','p4','p5','p7'], menuIds: ['m1','m2','m3','m4','m65'], userIds: ['u2'] },
  { id: 'r3', code: 'sim_trader', name: '仿真交易员', scope: 'institution', description: '仿真账户下单与盯盘', permissionIds: ['p1','p6','p7'], menuIds: ['m1','m5','m65'], userIds: ['u3'] },
  { id: 'r4', code: 'risk', name: '风控', scope: 'institution', description: '审计与设置变更（仍须服务端强制）', permissionIds: ['p1','p7','p9'], menuIds: ['m1','m65'], userIds: ['u4'] },
  { id: 'r5', code: 'readonly', name: '只读', scope: 'institution', description: '仅查看行情与审计摘要', permissionIds: ['p1','p7'], menuIds: ['m1','m65'], userIds: ['u5'] },
]

export const auditLogs: AuditLog[] = [
  { id: 'a1', time: '2026-12-07 15:21:08', actor: 'owner', action: 'auth.login', target: 'session', result: 'success', traceId: 'tr_8f2a1c', detail: 'solo owner 本地登录' },
  { id: 'a2', time: '2026-12-07 15:18:41', actor: 'analyst', action: 'studio.experiment.create', target: 'exp_cu_bias_01', result: 'success', traceId: 'tr_71bb90', detail: '创建实验：沪铜偏度截面' },
  { id: 'a3', time: '2026-12-07 14:55:12', actor: 'trader', action: 'sim.order.submit', target: 'cu2602', result: 'success', traceId: 'tr_44ae21', detail: '买入开仓 1 手 @ 市价' },
  { id: 'a4', time: '2026-12-07 14:40:03', actor: 'guest', action: 'sim.order.submit', target: 'IF2603', result: 'denied', traceId: 'tr_09cc77', detail: '角色 readonly 无 sim:trade' },
  { id: 'a5', time: '2026-12-07 13:12:56', actor: 'risk', action: 'settings.write', target: 'guardian.max_loss_day', result: 'success', traceId: 'tr_ab5510', detail: '日内亏损熔断 3% → 2.5%' },
  { id: 'a6', time: '2026-12-07 11:03:20', actor: 'owner', action: 'rbac.role.update', target: 'analyst', result: 'success', traceId: 'tr_cc9012', detail: '绑定权限 backtest:run' },
  { id: 'a7', time: '2026-12-06 22:17:44', actor: 'analyst', action: 'backtest.run', target: 'bt_egg_mom_12', result: 'error', traceId: 'tr_ee1209', detail: '数据缺口：JD 主力 2024-05-08' },
]

export const fields: FieldDef[] = [
  { id: 'f1', key: 'instrument.product', name: '品种代码', type: 'string', module: '行情', required: true, enumValues: [], description: '如 cu / jd / SR / IF' },
  { id: 'f2', key: 'instrument.exchange', name: '交易所', type: 'enum', module: '行情', required: true, enumValues: ['SHFE','DCE','CZCE','CFFEX','INE','GFEX'], description: '中国期货交易所代码' },
  { id: 'f3', key: 'watch.status', name: '盯盘状态', type: 'enum', module: '盯盘', required: true, enumValues: ['观察','持仓','回测','仿真'], description: '列表标签' },
  { id: 'f4', key: 'experiment.pit_mode', name: 'PIT 模式', type: 'enum', module: '研究', required: true, enumValues: ['strict','relaxed'], description: '因子计算时点约束' },
  { id: 'f5', key: 'guardian.max_loss_day', name: '日内亏损熔断', type: 'number', module: '风控', required: true, enumValues: [], description: '百分比，写入须审计' },
  { id: 'f6', key: 'audit.retain_days', name: '审计保留天数', type: 'number', module: '系统', required: false, enumValues: [], description: 'JSONL/SQLite 检索窗口' },
  { id: 'f7', key: 'ui.theme_default', name: '默认主题', type: 'enum', module: '系统', required: false, enumValues: ['dark','light'], description: '前端默认主题' },
]

export const watchRows: WatchRow[] = [
  { id: 'w1', symbol: 'cu2602', name: '沪铜2602', exchange: 'SHFE', last: 74820, changePct: 1.24, bias: 2.15, volume: 186420, openInterest: 214550, status: '观察', rulesPass: 5, rulesTotal: 6, spark: [1,2,1,3,2,4,3,5,4,6] },
  { id: 'w2', symbol: 'SR605', name: '白糖605', exchange: 'CZCE', last: 6128, changePct: -0.62, bias: -0.84, volume: 95210, openInterest: 301220, status: '持仓', rulesPass: 4, rulesTotal: 6, spark: [5,4,4,3,3,2,2,3,2,1] },
  { id: 'w3', symbol: 'jd2601', name: '鸡蛋2601', exchange: 'DCE', last: 3851, changePct: 0.41, bias: 1.02, volume: 42110, openInterest: 88240, status: '回测', rulesPass: 3, rulesTotal: 6, spark: [2,2,3,2,4,3,3,4,5,4] },
  { id: 'w4', symbol: 'IF2603', name: '沪深300股指2603', exchange: 'CFFEX', last: 4021.2, changePct: -0.18, bias: -0.22, volume: 68440, openInterest: 125880, status: '观察', rulesPass: 2, rulesTotal: 6, spark: [3,3,2,3,2,2,1,2,1,2] },
  { id: 'w5', symbol: 'au2602', name: '沪金2602', exchange: 'SHFE', last: 612.4, changePct: 0.88, bias: 1.46, volume: 120330, openInterest: 198760, status: '仿真', rulesPass: 6, rulesTotal: 6, spark: [1,1,2,2,3,3,4,5,5,6] },
  { id: 'w6', symbol: 'i2605', name: '铁矿石2605', exchange: 'DCE', last: 812.5, changePct: -1.05, bias: -1.32, volume: 301240, openInterest: 512880, status: '观察', rulesPass: 1, rulesTotal: 6, spark: [6,5,5,4,3,3,2,2,1,1] },
]
