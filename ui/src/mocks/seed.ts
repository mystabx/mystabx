import type {
  AuditLog, FieldDef, WatchRow, SysUser,
} from '@/shared/types/admin'

export const DEMO_PASSWORD = 'mystabx'

/** Fallback user directory for local demo login labels; list CRUD uses /v1/admin/users. */
export const users: SysUser[] = [
  { id: 'u1', username: 'owner', displayName: '本机 Owner', email: 'owner@localhost', status: 'active', roleIds: ['role-owner'], mode: 'solo', lastLoginAt: '2026-12-07 15:20:11' },
]

export const auditLogs: AuditLog[] = [
  { id: 'a1', time: '2026-12-07 15:21:08', actor: 'owner', action: 'auth.login', target: 'session', result: 'success', traceId: 'tr_8f2a1c', detail: 'solo owner 本地登录' },
  { id: 'a2', time: '2026-12-07 15:18:41', actor: 'analyst', action: 'studio.experiment.create', target: 'exp_cu_bias_01', result: 'success', traceId: 'tr_71bb90', detail: '创建实验：沪铜偏度截面' },
  { id: 'a3', time: '2026-12-07 14:55:12', actor: 'trader', action: 'sim.order.submit', target: 'cu2602', result: 'success', traceId: 'tr_44ae21', detail: '买入开仓 1 手 @ 市价' },
  { id: 'a4', time: '2026-12-07 14:40:03', actor: 'guest', action: 'sim.order.submit', target: 'IF2603', result: 'denied', traceId: 'tr_09cc77', detail: '角色 readonly 无 sim:trade' },
  { id: 'a5', time: '2026-12-07 13:12:56', actor: 'risk', action: 'settings.write', target: 'guardian.max_loss_day', result: 'success', traceId: 'tr_ab5510', detail: '日内亏损熔断 3% → 2.5%' },
  { id: 'a6', time: '2026-12-07 11:03:20', actor: 'owner', action: 'rbac.role.update', target: 'analyst', result: 'success', traceId: 'tr_cc9012', detail: '绑定菜单 system.roles' },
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
