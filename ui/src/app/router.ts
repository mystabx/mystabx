import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const stub = () => import('@/views/futures/StubView.vue')

export const router = createRouter({
  history: createWebHistory(),
  routes: [
    {
      path: '/login',
      name: 'login',
      component: () => import('@/views/auth/LoginView.vue'),
      meta: { public: true },
    },
    {
      path: '/',
      component: () => import('@/layouts/AppShell.vue'),
      redirect: '/workbench',
      children: [
        {
          path: 'workbench',
          name: 'workbench',
          component: () => import('@/views/workbench/WorkbenchView.vue'),
          meta: { title: '工作台', subtitle: '量化交易台首页', hideHead: true },
        },

        { path: 'trade', redirect: '/trade/market' },
        {
          path: 'trade/market',
          name: 'trade-market',
          component: () => import('@/views/market/MarketView.vue'),
          meta: { title: '行情中心', subtitle: 'CTP 行情订阅、盘口与 K 线' },
        },
        {
          path: 'trade/terminal',
          name: 'trade-terminal',
          component: () => import('@/views/sim/SimView.vue'),
          meta: { title: '交易终端', subtitle: '手动报单、撤单与成交回报' },
        },
        {
          path: 'trade/positions',
          name: 'trade-positions',
          component: stub,
          meta: { title: '持仓与资金', subtitle: '当前渠道的持仓明细、保证金与可用资金' },
        },
        {
          path: 'trade/orders',
          name: 'trade-orders',
          component: stub,
          meta: { title: '委托与成交', subtitle: '当日委托、成交明细与撤单记录' },
        },

        { path: 'strategy', redirect: '/strategy/lab' },
        {
          path: 'strategy/lab',
          name: 'strategy-lab',
          component: () => import('@/views/workbench/StrategyView.vue'),
          meta: { title: '策略实验室', subtitle: '策略模板、信号调试与运行控制' },
        },
        {
          path: 'strategy/backtest',
          name: 'strategy-backtest',
          component: () => import('@/views/workbench/BacktestView.vue'),
          meta: { title: '回测分析', subtitle: '历史行情回放、绩效报告与归因' },
        },
        {
          path: 'strategy/optimize',
          name: 'strategy-optimize',
          component: stub,
          meta: { title: '参数优化', subtitle: '网格 / 遗传算法参数寻优' },
        },
        {
          path: 'strategy/portfolio',
          name: 'strategy-portfolio',
          component: stub,
          meta: { title: '组合管理', subtitle: '多策略资金分配与风险监控' },
        },

        { path: 'data', redirect: '/data/channels' },
        {
          path: 'data/channels',
          name: 'data-channels',
          component: stub,
          meta: { title: '渠道管理', subtitle: '管理 SimNow / 宏源仿真交易环境' },
        },
        {
          path: 'data/instruments',
          name: 'data-instruments',
          component: stub,
          meta: { title: '合约信息', subtitle: '合约乘数、最小变动价位与保证金率' },
        },
        {
          path: 'data/calendar',
          name: 'data-calendar',
          component: stub,
          meta: { title: '交易日历', subtitle: '交易日、夜盘与节假日安排' },
        },
        {
          path: 'data/reconcile',
          name: 'data-reconcile',
          component: stub,
          meta: { title: '收盘对账', subtitle: '自落库 K 线与行情快照核对' },
        },
        {
          path: 'data/review',
          name: 'data-review',
          component: stub,
          meta: { title: '复盘记录', subtitle: '方向判断留存与复核' },
        },

        { path: 'system', redirect: '/system/users' },
        {
          path: 'system/users',
          name: 'users',
          component: () => import('@/views/system/UsersView.vue'),
          meta: { title: '用户管理', subtitle: '本地账号增删改查', hideHead: true },
        },
        {
          path: 'system/risk',
          name: 'system-risk',
          component: () => import('@/views/system/RiskSettingsView.vue'),
          meta: { title: '风控设置', subtitle: '限额、频率与只平不开规则' },
        },
        {
          path: 'system/logs',
          name: 'system-logs',
          component: () => import('@/views/system/AuditView.vue'),
          meta: { title: '运行日志', subtitle: '运行日志与操作审计' },
        },
        {
          path: 'system/settings',
          name: 'system-settings',
          component: () => import('@/views/system/SettingsView.vue'),
          meta: { title: '系统设置', subtitle: '环境、路径与参数配置' },
        },
        {
          path: 'system/compliance',
          name: 'system-compliance',
          component: () => import('@/views/system/ComplianceView.vue'),
          meta: { title: '合规取证', subtitle: '连接状态、报撤单计数与不支持项' },
        },
        {
          path: 'system/stability',
          name: 'system-stability',
          component: () => import('@/views/system/StabilityView.vue'),
          meta: { title: '压测静默', subtitle: '期货压测需手动开始，休市只统计' },
        },

        /* 旧路径兼容 + RBAC 管理面（不在参考侧栏主 IA 中） */
        { path: 'watch', redirect: '/trade/market' },
        { path: 'market', redirect: '/trade/market' },
        { path: 'sim', redirect: '/trade/terminal' },
        { path: 'risk', redirect: '/system/risk' },
        { path: 'studio', redirect: '/strategy/lab' },
        { path: 'backtest', redirect: '/strategy/backtest' },
        {
          path: 'system/roles',
          name: 'roles',
          component: () => import('@/views/system/RolesView.vue'),
          meta: { title: '角色管理', subtitle: '绑定权限与菜单 · 服务端强制' },
        },
        {
          path: 'system/permissions',
          name: 'permissions',
          component: () => import('@/views/system/PermissionsView.vue'),
          meta: { title: '权限管理', subtitle: '权限点码表' },
        },
        {
          path: 'system/menus',
          name: 'menus',
          component: () => import('@/views/system/MenusView.vue'),
          meta: { title: '菜单管理', subtitle: '树形菜单 · 可见性 · 权限绑定' },
        },
        {
          path: 'system/audit',
          name: 'audit',
          component: () => import('@/views/system/AuditView.vue'),
          meta: { title: '审计日志', subtitle: 'actor · action · trace_id' },
        },
        {
          path: 'system/fields',
          name: 'fields',
          component: () => import('@/views/system/FieldsView.vue'),
          meta: { title: '字段管理', subtitle: '字典与字段元数据' },
        },
      ],
    },
    { path: '/:pathMatch(.*)*', redirect: '/workbench' },
  ],
})

router.beforeEach((to) => {
  const auth = useAuthStore()
  if (!to.meta.public && !auth.isAuthenticated) {
    return { path: '/login', query: { redirect: to.fullPath } }
  }
  if (to.path === '/login' && auth.isAuthenticated) return { path: '/workbench' }
  return true
})
