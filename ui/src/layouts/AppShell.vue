<script setup lang="ts">
import { computed, onMounted, onUnmounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useThemeStore } from '@/stores/theme'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const theme = useThemeStore()
const menuOpen = ref(false)

type NavLeaf = { to: string; label: string }
type NavGroup = { key: string; label: string; items: NavLeaf[] }

const topActions: NavLeaf[] = [
  { to: '/watch', label: '合约搜索' },
  { to: '/instruments', label: '自选合约' },
  { to: '/market', label: '行情刷新' },
]

const mainItems: NavLeaf[] = [
  { to: '/workbench', label: '工作台' },
  { to: '/watch', label: '盯盘' },
  { to: '/market', label: '行情缓冲' },
  { to: '/sim', label: '仿真交易' },
  { to: '/risk', label: '风控预检' },
]

const groups: NavGroup[] = [
  {
    key: 'contract',
    label: '合约与品种',
    items: [
      { to: '/instruments', label: '合约列表' },
      { to: '/products', label: '品种映射' },
      { to: '/dominant', label: '主力连续' },
    ],
  },
  {
    key: 'basis',
    label: '基差与期限',
    items: [
      { to: '/basis', label: '基差监控' },
      { to: '/term-structure', label: '期限结构' },
    ],
  },
  {
    key: 'margin',
    label: '资金与保证金',
    items: [
      { to: '/account', label: '资金账户' },
      { to: '/margin', label: '保证金率' },
    ],
  },
  {
    key: 'strategy',
    label: '策略研究',
    items: [
      { to: '/studio', label: '研究工作室' },
      { to: '/strategy', label: '策略编辑' },
      { to: '/backtest', label: '历史回测' },
    ],
  },
  {
    key: 'system',
    label: '系统管理',
    items: [
      { to: '/system/users', label: '用户管理' },
      { to: '/system/roles', label: '角色管理' },
      { to: '/system/permissions', label: '权限管理' },
      { to: '/system/menus', label: '菜单管理' },
      { to: '/system/audit', label: '审计日志' },
      { to: '/system/fields', label: '字段管理' },
    ],
  },
]

const topSections = [
  { key: 'workbench', label: '工作台', to: '/workbench', home: true },
  { key: 'trade', label: '交易中心', to: '/watch' },
  { key: 'strategy', label: '策略中心', to: '/studio' },
  { key: 'system', label: '系统管理', to: '/system/users' },
]

const openGroups = reactive<Record<string, boolean>>({
  contract: true,
  basis: true,
  margin: true,
  strategy: true,
  system: true,
})

const quotes = [
  { symbol: 'cu2602', last: '74820', pct: '+1.24', up: true },
  { symbol: 'rb2605', last: '3521', pct: '-0.48', up: false },
  { symbol: 'au2602', last: '612.4', pct: '+0.88', up: true },
]

const activeTop = computed(() => {
  const path = route.path
  if (path.startsWith('/system')) return 'system'
  if (path.startsWith('/studio') || path.startsWith('/strategy') || path.startsWith('/backtest')) return 'strategy'
  if (
    path.startsWith('/watch') ||
    path.startsWith('/market') ||
    path.startsWith('/sim') ||
    path.startsWith('/risk') ||
    path.startsWith('/instruments') ||
    path.startsWith('/products') ||
    path.startsWith('/dominant') ||
    path.startsWith('/basis') ||
    path.startsWith('/term-structure') ||
    path.startsWith('/account') ||
    path.startsWith('/margin')
  ) {
    return 'trade'
  }
  return 'workbench'
})

const title = computed(() => (route.meta.title as string) || '工作台')
const subtitle = computed(() => (route.meta.subtitle as string) || '')
const avatarLetter = computed(() => (auth.user?.displayName || auth.user?.username || 'U').slice(0, 1).toUpperCase())

function isActive(path: string) {
  return route.path === path || route.path.startsWith(`${path}/`)
}

function toggleGroup(key: string) {
  openGroups[key] = !openGroups[key]
}

function logout() {
  menuOpen.value = false
  auth.logout()
  router.replace('/login')
}

function onDocClick(e: MouseEvent) {
  const target = e.target as HTMLElement | null
  if (!target?.closest('.user')) menuOpen.value = false
}

onMounted(() => document.addEventListener('click', onDocClick))
onUnmounted(() => document.removeEventListener('click', onDocClick))
</script>

<template>
  <div class="desk">
    <header class="topbar">
      <router-link class="brand" to="/workbench" aria-label="mystabx">
        <img class="brand-wordmark" src="/brand/wordmark-on-brand.png" alt="mystabx" />
      </router-link>

      <nav class="top-nav" aria-label="主导航">
        <template v-for="section in topSections" :key="section.key">
          <router-link :to="section.to" :class="{ active: activeTop === section.key }">
            {{ section.label }}
          </router-link>
          <span v-if="section.home" class="divider" aria-hidden="true" />
        </template>
      </nav>

      <div class="top-right">
        <button
          class="icon-btn"
          type="button"
          :title="theme.theme === 'dark' ? '切换浅色模式' : '切换深色模式'"
          @click="theme.toggle()"
        >
          <svg v-if="theme.theme !== 'dark'" viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
            <path
              fill="currentColor"
              d="M240.448 240.448a384 384 0 1 0 559.424 525.696 448 448 0 0 1-542.016-542.08 391 391 0 0 0-17.408 16.384m181.056 362.048a384 384 0 0 0 525.632 16.384A448 448 0 1 1 405.056 76.8a384 384 0 0 0 16.448 525.696"
            />
          </svg>
          <svg v-else viewBox="0 0 1024 1024" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
            <path
              fill="currentColor"
              d="M512 704a192 192 0 1 0 0-384 192 192 0 0 0 0 384m0 64a256 256 0 1 1 0-512 256 256 0 0 1 0 512m0-704a32 32 0 0 1 32 32v64a32 32 0 0 1-64 0V96a32 32 0 0 1 32-32m0 768a32 32 0 0 1 32 32v64a32 32 0 1 1-64 0v-64a32 32 0 0 1 32-32M195.2 195.2a32 32 0 0 1 45.248 0l45.248 45.248a32 32 0 1 1-45.248 45.248L195.2 240.448a32 32 0 0 1 0-45.248m543.104 543.104a32 32 0 0 1 45.248 0l45.248 45.248a32 32 0 1 1-45.248 45.248l-45.248-45.248a32 32 0 0 1 0-45.248M96 480a32 32 0 0 1 32-32h64a32 32 0 0 1 0 64H128a32 32 0 0 1-32-32m768 0a32 32 0 0 1 32-32h64a32 32 0 1 1 0 64h-64a32 32 0 0 1-32-32M240.448 828.8a32 32 0 0 1 0-45.248l45.248-45.248a32 32 0 0 1 45.248 45.248L285.696 828.8a32 32 0 0 1-45.248 0m543.104-543.104a32 32 0 0 1 0-45.248l45.248-45.248a32 32 0 0 1 45.248 45.248l-45.248 45.248a32 32 0 0 1-45.248 0"
            />
          </svg>
        </button>

        <div class="user" @click.stop="menuOpen = !menuOpen">
          <span class="avatar">{{ avatarLetter }}</span>
          <span class="user-name">{{ auth.user?.displayName || auth.user?.username }}</span>
          <span class="user-chevron" aria-hidden="true">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8">
              <path d="m6 9 6 6 6-6" stroke-linecap="round" stroke-linejoin="round" />
            </svg>
          </span>
          <div class="user-menu" :class="{ open: menuOpen }">
            <button type="button" @click="logout">退出登录</button>
          </div>
        </div>
      </div>
    </header>

    <div class="shell">
      <aside class="sidebar" aria-label="期货导航">
        <div class="side-scroll">
          <div class="side-block">
            <div class="side-label">快捷</div>
            <div class="side-actions">
              <router-link v-for="a in topActions" :key="a.to + a.label" :to="a.to" class="side-action">{{ a.label }}</router-link>
            </div>
          </div>

          <div class="side-block">
            <div class="side-label">主功能</div>
            <nav class="side-main">
              <router-link
                v-for="item in mainItems"
                :key="item.to"
                :to="item.to"
                class="side-item"
                :class="{ active: isActive(item.to) }"
              >
                {{ item.label }}
              </router-link>
            </nav>
          </div>

          <div v-for="group in groups" :key="group.key" class="side-group">
            <button class="group-head" type="button" @click="toggleGroup(group.key)">
              <span>{{ group.label }}</span>
              <span class="chev" :class="{ open: openGroups[group.key] }">▾</span>
            </button>
            <div v-show="openGroups[group.key]" class="group-body">
              <router-link
                v-for="item in group.items"
                :key="item.to"
                :to="item.to"
                class="side-item nested"
                :class="{ active: isActive(item.to) }"
              >
                {{ item.label }}
              </router-link>
            </div>
          </div>
        </div>

        <div class="side-foot">
          <div class="quote-strip" aria-label="行情条">
            <div v-for="q in quotes" :key="q.symbol" class="quote">
              <span class="q-sym">{{ q.symbol }}</span>
              <span class="q-last mono">{{ q.last }}</span>
              <span class="q-pct mono" :class="q.up ? 'up' : 'down'">{{ q.pct }}%</span>
            </div>
          </div>
          <div class="foot-actions">
            <button class="foot-btn" type="button" @click="theme.toggle()">
              {{ theme.theme === 'dark' ? '浅色' : '深色' }}
            </button>
            <router-link class="foot-btn" to="/system/fields">设置</router-link>
            <span class="env-pill">{{ auth.user?.mode === 'solo' ? 'Solo' : '机构' }} · PAPER</span>
          </div>
        </div>
      </aside>

      <main class="main">
        <div class="page-head">
          <div>
            <h1>{{ title }}</h1>
            <p v-if="subtitle">{{ subtitle }}</p>
          </div>
        </div>
        <section class="content">
          <router-view />
        </section>
      </main>
    </div>
  </div>
</template>

<style scoped>
.desk {
  --desk-topbar-h: 50px;
  --side-w: 228px;
  min-height: 100%;
  background: var(--bg-1);
  color: var(--text-1);
}

.topbar {
  position: sticky;
  top: 0;
  z-index: 30;
  display: flex;
  align-items: center;
  height: var(--desk-topbar-h);
  padding: 0 16px 0 0;
  background: linear-gradient(90deg, #2e5cf6 0%, #2551e8 55%, #1f47d8 100%);
  box-shadow: 0 2px 10px rgba(20, 46, 150, 0.28);
  color: #fff;
}

.brand {
  display: flex;
  align-items: center;
  justify-content: flex-start;
  width: var(--side-w);
  padding: 0 14px;
  flex-shrink: 0;
}

.brand-wordmark {
  display: block;
  height: 26px;
  width: auto;
  max-width: 168px;
  object-fit: contain;
  filter: drop-shadow(0 1px 2px rgba(0, 0, 0, 0.18));
}

.top-nav {
  display: flex;
  align-items: stretch;
  align-self: stretch;
  gap: 2px;
  margin-left: 4px;
  min-width: 0;
  overflow-x: auto;
}

.top-nav a {
  position: relative;
  display: inline-flex;
  align-items: center;
  height: 100%;
  padding: 0 14px;
  font-size: 14px;
  font-weight: 500;
  color: rgba(255, 255, 255, 0.9);
  white-space: nowrap;
}

.top-nav a:hover {
  background: rgba(255, 255, 255, 0.12);
  color: #fff;
}

.top-nav a.active {
  background: rgba(255, 255, 255, 0.14);
  color: #fff;
}

.top-nav a.active::after {
  content: '';
  position: absolute;
  left: 12px;
  right: 12px;
  bottom: 0;
  height: 2px;
  border-radius: 2px 2px 0 0;
  background: #fff;
}

.top-nav .divider {
  width: 1px;
  align-self: center;
  height: 18px;
  margin: 0 8px;
  background: rgba(255, 255, 255, 0.3);
}

.top-right {
  display: flex;
  align-items: center;
  gap: 10px;
  margin-left: auto;
}

.icon-btn {
  display: grid;
  place-items: center;
  width: 32px;
  height: 32px;
  border: none;
  border-radius: 8px;
  background: transparent;
  color: rgba(255, 255, 255, 0.92);
  cursor: pointer;
}

.icon-btn:hover { background: rgba(255, 255, 255, 0.16); }
.icon-btn svg { width: 18px; height: 18px; }

.user {
  position: relative;
  display: flex;
  align-items: center;
  gap: 7px;
  padding: 3px 6px;
  border-radius: 8px;
  cursor: pointer;
}
.user:hover { background: rgba(255, 255, 255, 0.12); }
.avatar {
  display: grid;
  place-items: center;
  width: 28px;
  height: 28px;
  border-radius: 50%;
  background: rgba(255, 255, 255, 0.24);
  color: #fff;
  font-size: 12px;
  font-weight: 700;
}
.user-name { font-size: 13px; color: #fff; }
.user-chevron { width: 13px; height: 13px; opacity: 0.9; }
.user-chevron svg { width: 13px; height: 13px; }
.user-menu {
  position: absolute;
  top: calc(100% + 6px);
  right: 0;
  display: none;
  min-width: 132px;
  padding: 6px;
  border-radius: 8px;
  background: var(--bg-2);
  border: 1px solid var(--border);
  box-shadow: var(--shadow-modal);
  color: var(--text-1);
}
.user-menu.open { display: block; }
.user-menu button {
  width: 100%;
  padding: 8px 10px;
  border: none;
  border-radius: 6px;
  background: transparent;
  font-size: 13px;
  text-align: left;
  color: var(--text-1);
  cursor: pointer;
}
.user-menu button:hover { background: var(--bg-hover); }

.shell {
  display: flex;
  min-height: calc(100vh - var(--desk-topbar-h));
  background: var(--bg-1);
}

.sidebar {
  position: sticky;
  top: var(--desk-topbar-h);
  display: flex;
  flex-direction: column;
  flex: 0 0 var(--side-w);
  width: var(--side-w);
  height: calc(100vh - var(--desk-topbar-h));
  background: #0d111a;
  color: #cbd5e1;
  border-right: 1px solid rgba(148, 163, 184, 0.14);
}

.side-scroll {
  flex: 1;
  min-height: 0;
  overflow: auto;
  padding: 10px 8px 12px;
}

.side-block { margin-bottom: 10px; }
.side-label {
  padding: 4px 10px 6px;
  font-size: 11px;
  letter-spacing: 0.08em;
  color: #64748b;
  text-transform: uppercase;
}

.side-actions {
  display: grid;
  grid-template-columns: 1fr;
  gap: 4px;
}
.side-action {
  height: 30px;
  padding: 0 10px;
  border-radius: 6px;
  font-size: 12px;
  color: #94a3b8;
  background: rgba(148, 163, 184, 0.08);
  border: 1px solid rgba(148, 163, 184, 0.12);
}
.side-action:hover {
  color: #e2e8f0;
  background: rgba(148, 163, 184, 0.14);
}

.side-main, .group-body { display: grid; gap: 2px; }

.side-item {
  display: flex;
  align-items: center;
  height: 34px;
  padding: 0 10px;
  border-radius: 6px;
  font-size: 13px;
  color: #94a3b8;
}
.side-item.nested { padding-left: 18px; font-size: 12px; }
.side-item:hover { background: rgba(148, 163, 184, 0.1); color: #e2e8f0; }
.side-item.active {
  background: rgba(46, 92, 246, 0.22);
  color: #93c5fd;
  font-weight: 600;
}

.side-group { margin-top: 6px; }
.group-head {
  width: 100%;
  display: flex;
  align-items: center;
  justify-content: space-between;
  height: 30px;
  padding: 0 10px;
  border: none;
  border-radius: 6px;
  background: transparent;
  color: #64748b;
  font-size: 11px;
  letter-spacing: 0.06em;
  cursor: pointer;
}
.group-head:hover { color: #94a3b8; background: rgba(148, 163, 184, 0.06); }
.chev { transition: transform 0.15s ease; }
.chev.open { transform: rotate(180deg); }

.side-foot {
  border-top: 1px solid rgba(148, 163, 184, 0.14);
  padding: 10px 8px 12px;
  background: #0a0e16;
}

.quote-strip {
  display: grid;
  gap: 4px;
  margin-bottom: 8px;
}
.quote {
  display: grid;
  grid-template-columns: 1fr auto auto;
  gap: 8px;
  align-items: center;
  padding: 4px 8px;
  border-radius: 6px;
  background: rgba(148, 163, 184, 0.06);
  font-size: 11px;
}
.q-sym { color: #cbd5e1; font-weight: 600; }
.q-last { color: #e2e8f0; }
.q-pct.up { color: #f87171; }
.q-pct.down { color: #34d399; }

.foot-actions {
  display: flex;
  align-items: center;
  gap: 6px;
  flex-wrap: wrap;
}
.foot-btn {
  height: 26px;
  padding: 0 8px;
  border-radius: 6px;
  border: 1px solid rgba(148, 163, 184, 0.18);
  background: rgba(148, 163, 184, 0.08);
  color: #94a3b8;
  font-size: 11px;
  cursor: pointer;
}
.foot-btn:hover { color: #e2e8f0; background: rgba(148, 163, 184, 0.14); }
.env-pill {
  margin-left: auto;
  font-size: 10px;
  color: #93c5fd;
  background: rgba(46, 92, 246, 0.18);
  border-radius: 999px;
  padding: 3px 8px;
}

.main {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  padding: 16px 20px 12px;
  background: var(--bg-1);
  color: var(--text-1);
  min-height: calc(100vh - var(--desk-topbar-h));
}

.page-head { margin-bottom: 12px; flex-shrink: 0; }
.page-head h1 { margin: 0; font-size: 20px; font-weight: 600; color: var(--text-1); }
.page-head p { margin: 4px 0 0; color: var(--text-3); font-size: 12px; }

.content {
  flex: 1;
  min-height: 0;
  display: flex;
  flex-direction: column;
}

.content > :deep(*) {
  flex: 1;
  min-height: 0;
}

@media (max-width: 900px) {
  .brand { width: auto; }
  .brand-wordmark { height: 20px; max-width: 120px; }
  .user-name { display: none; }
  .sidebar { display: none; }
}
</style>
