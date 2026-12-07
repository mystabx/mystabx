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
        { path: 'workbench', name: 'workbench', component: () => import('@/views/workbench/WorkbenchView.vue'), meta: { title: '工作台', subtitle: '量化交易台首页' } },
        { path: 'watch', name: 'watch', component: () => import('@/views/market/WatchView.vue'), meta: { title: '盯盘', subtitle: '合约观察 · 规则校验 · 仿真联动' } },
        { path: 'market', name: 'market', component: () => import('@/views/market/MarketView.vue'), meta: { title: '行情缓冲', subtitle: '热 Tick 环形缓冲演示（非权威）' } },
        { path: 'studio', name: 'studio', component: () => import('@/views/studio/StudioView.vue'), meta: { title: '研究工作室', subtitle: '因子 · 实验 · studio.api' } },
        { path: 'strategy', name: 'strategy', component: () => import('@/views/workbench/StrategyView.vue'), meta: { title: '策略编辑', subtitle: 'Python 脚本版本与受控回测入口' } },
        { path: 'backtest', name: 'backtest', component: () => import('@/views/workbench/BacktestView.vue'), meta: { title: '历史回测', subtitle: '实验产物与报告浏览' } },
        { path: 'sim', name: 'sim', component: () => import('@/views/sim/SimView.vue'), meta: { title: '仿真交易', subtitle: 'SimNow / 本机 Gateway · Guardian 强制' } },
        { path: 'risk', name: 'risk', component: () => import('@/views/risk/RiskView.vue'), meta: { title: '风控预检', subtitle: '前端仅展示；Guardian 权威在 Runtime' } },

        { path: 'instruments', name: 'instruments', component: stub, meta: { title: '合约列表', subtitle: '期货合约检索与自选（stub）' } },
        { path: 'products', name: 'products', component: stub, meta: { title: '品种映射', subtitle: '品种代码 / 交易所 / 乘数（stub）' } },
        { path: 'dominant', name: 'dominant', component: stub, meta: { title: '主力连续', subtitle: '主力合约与连续合约映射（stub）' } },
        { path: 'basis', name: 'basis', component: stub, meta: { title: '基差监控', subtitle: '现货-期货基差观察（stub）' } },
        { path: 'term-structure', name: 'term-structure', component: stub, meta: { title: '期限结构', subtitle: '近远月价差与曲线（stub）' } },
        { path: 'account', name: 'account', component: stub, meta: { title: '资金账户', subtitle: '权益 / 可用 / 保证金占用（stub）' } },
        { path: 'margin', name: 'margin', component: stub, meta: { title: '保证金率', subtitle: '品种保证金与风险度（stub）' } },

        { path: 'system/users', name: 'users', component: () => import('@/views/system/UsersView.vue'), meta: { title: '用户管理', subtitle: 'solo owner 与机构多用户' } },
        { path: 'system/roles', name: 'roles', component: () => import('@/views/system/RolesView.vue'), meta: { title: '角色管理', subtitle: '绑定权限与菜单 · 服务端强制' } },
        { path: 'system/permissions', name: 'permissions', component: () => import('@/views/system/PermissionsView.vue'), meta: { title: '权限管理', subtitle: '权限点码表' } },
        { path: 'system/menus', name: 'menus', component: () => import('@/views/system/MenusView.vue'), meta: { title: '菜单管理', subtitle: '树形菜单 · 可见性 · 权限绑定' } },
        { path: 'system/audit', name: 'audit', component: () => import('@/views/system/AuditView.vue'), meta: { title: '审计日志', subtitle: 'actor · action · trace_id' } },
        { path: 'system/fields', name: 'fields', component: () => import('@/views/system/FieldsView.vue'), meta: { title: '字段管理', subtitle: '字典与字段元数据' } },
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
