<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import { useThemeStore } from '@/stores/theme'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const theme = useThemeStore()
const menuOpen = ref(false)

type NavLeaf = { to: string; label: string; icon: string }
type TopSection = { key: string; label: string; to: string; home?: boolean }

const ICONS: Record<string, string> = {
  home: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1V10Z" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  chart: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M3 17l5-5 4 3 6-7" stroke-linecap="round" stroke-linejoin="round"></path><path d="M3 21h18" stroke-linecap="round"></path></svg>',
  swap: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M4 8h13l-3-3M20 16H7l3 3" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  wallet: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="6" width="18" height="13" rx="2"></rect><path d="M3 10h18" stroke-linecap="round"></path></svg>',
  list: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M8 6h13M8 12h13M8 18h13" stroke-linecap="round"></path><path d="M3 6h.01M3 12h.01M3 18h.01" stroke-linecap="round"></path></svg>',
  flask: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M9 3h6M10 3v6l-5 9a1 1 0 0 0 .9 1.5h12.2A1 1 0 0 0 19 18l-5-9V3" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  history: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M3 12a9 9 0 1 0 3-6.7" stroke-linecap="round"></path><path d="M3 4v5h5" stroke-linecap="round" stroke-linejoin="round"></path><path d="M12 8v4l3 2" stroke-linecap="round"></path></svg>',
  sliders: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M4 8h16M4 16h16" stroke-linecap="round"></path><circle cx="9" cy="8" r="2"></circle><circle cx="15" cy="16" r="2"></circle></svg>',
  layers: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M12 3 3 8l9 5 9-5-9-5Z" stroke-linejoin="round"></path><path d="M3 13l9 5 9-5" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  database: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><ellipse cx="12" cy="5" rx="8" ry="3"></ellipse><path d="M4 5v14c0 1.7 3.6 3 8 3s8-1.3 8-3V5" stroke-linecap="round"></path><path d="M4 12c0 1.7 3.6 3 8 3s8-1.3 8-3" stroke-linecap="round"></path></svg>',
  file: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8l-5-5Z" stroke-linejoin="round"></path><path d="M14 3v5h5" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  calendar: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="5" width="18" height="16" rx="2"></rect><path d="M3 10h18M8 3v4M16 3v4" stroke-linecap="round"></path></svg>',
  users: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2" stroke-linecap="round" stroke-linejoin="round"></path><circle cx="9" cy="7" r="4"></circle><path d="M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  shield: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M12 3 5 6v6c0 4.4 3 7.6 7 9 4-1.4 7-4.6 7-9V6l-7-3Z" stroke-linejoin="round"></path><path d="m9 12 2 2 4-4" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  activity: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><path d="M22 12h-4l-3 7-4-14-3 7H2" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  terminal: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><rect x="3" y="4" width="18" height="16" rx="2"></rect><path d="m7 9 3 3-3 3M13 15h4" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
  gear: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7"><circle cx="12" cy="12" r="3"></circle><path d="M19.4 15a1.7 1.7 0 0 0 .34 1.87l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.7 1.7 0 0 0-1.87-.34 1.7 1.7 0 0 0-1 1.55V21a2 2 0 1 1-4 0v-.09a1.7 1.7 0 0 0-1.11-1.55 1.7 1.7 0 0 0-1.87.34l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.7 1.7 0 0 0 4.6 15a1.7 1.7 0 0 0-1.55-1H3a2 2 0 1 1 0-4h.09a1.7 1.7 0 0 0 1.55-1.11 1.7 1.7 0 0 0-.34-1.87l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.7 1.7 0 0 0 9 4.6a1.7 1.7 0 0 0 1-1.55V3a2 2 0 1 1 4 0v.09a1.7 1.7 0 0 0 1 1.55 1.7 1.7 0 0 0 1.87-.34l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.7 1.7 0 0 0-.34 1.87V9a1.7 1.7 0 0 0 1.55 1H21a2 2 0 1 1 0 4h-.09a1.7 1.7 0 0 0-1.51 1Z" stroke-linecap="round" stroke-linejoin="round"></path></svg>',
}

const topSections: TopSection[] = [
  { key: 'workbench', label: '工作台', to: '/workbench', home: true },
  { key: 'trade', label: '交易中心', to: '/trade' },
  { key: 'strategy', label: '策略中心', to: '/strategy' },
  { key: 'data', label: '数据中心', to: '/data' },
  { key: 'system', label: '系统管理', to: '/system' },
]

const TOP_ICONS: Record<string, string> = {
  workbench: 'home',
  trade: 'chart',
  strategy: 'flask',
  data: 'database',
  system: 'gear',
}

const sectionMenus: Record<string, NavLeaf[]> = {
  trade: [
    { to: '/trade/market', label: '行情中心', icon: 'chart' },
    { to: '/trade/terminal', label: '交易终端', icon: 'swap' },
    { to: '/trade/positions', label: '持仓与资金', icon: 'wallet' },
    { to: '/trade/orders', label: '委托与成交', icon: 'list' },
  ],
  strategy: [
    { to: '/strategy/lab', label: '策略实验室', icon: 'flask' },
    { to: '/strategy/backtest', label: '回测分析', icon: 'history' },
    { to: '/strategy/optimize', label: '参数优化', icon: 'sliders' },
    { to: '/strategy/portfolio', label: '组合管理', icon: 'layers' },
  ],
  data: [
    { to: '/data/channels', label: '渠道管理', icon: 'layers' },
    { to: '/data/instruments', label: '合约信息', icon: 'file' },
    { to: '/data/calendar', label: '交易日历', icon: 'calendar' },
    { to: '/data/reconcile', label: '收盘对账', icon: 'file' },
    { to: '/data/review', label: '复盘记录', icon: 'history' },
  ],
  system: [
    { to: '/system/users', label: '用户管理', icon: 'users' },
    { to: '/system/risk', label: '风控设置', icon: 'shield' },
    { to: '/system/logs', label: '运行日志', icon: 'terminal' },
    { to: '/system/settings', label: '系统设置', icon: 'gear' },
    { to: '/system/compliance', label: '合规取证', icon: 'shield' },
    { to: '/system/stability', label: '压测静默', icon: 'activity' },
  ],
}

const activeTop = computed(() => {
  const path = route.path
  if (path.startsWith('/trade') || path.startsWith('/watch') || path.startsWith('/market') || path.startsWith('/sim')) return 'trade'
  if (path.startsWith('/strategy') || path.startsWith('/studio') || path.startsWith('/backtest')) return 'strategy'
  if (path.startsWith('/data')) return 'data'
  if (path.startsWith('/system') || path.startsWith('/risk')) return 'system'
  return 'workbench'
})

const showSidebar = computed(() => activeTop.value !== 'workbench')
const sideItems = computed(() => sectionMenus[activeTop.value] || [])
const title = computed(() => (route.meta.title as string) || '工作台')
const subtitle = computed(() => (route.meta.subtitle as string) || '')
const avatarLetter = computed(() => (auth.user?.displayName || auth.user?.username || 'U').slice(0, 1).toUpperCase())
const envLive = computed(() => false)

function isActive(path: string) {
  return route.path === path || route.path.startsWith(`${path}/`)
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
  <div class="desk" :class="{ 'view-workbench': !showSidebar }">
    <header class="topbar">
      <nav class="top-nav" aria-label="主导航">
        <template v-for="section in topSections" :key="section.key">
          <router-link
            :to="section.to"
            :class="[
              { active: activeTop === section.key },
              section.home ? 'home-item' : '',
            ]"
          >
            <span class="nav-icon" v-html="ICONS[TOP_ICONS[section.key]]" />
            {{ section.label }}
          </router-link>
          <span v-if="section.home" class="divider" aria-hidden="true" />
        </template>
      </nav>

      <router-link class="brand" to="/workbench" aria-label="MYSTABX">
        <img class="brand-wordmark" src="/brand/wordmark-on-brand.png" alt="MYSTABX" />
      </router-link>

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

        <button class="icon-btn" type="button" title="通知" aria-label="通知">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true">
            <path d="M18 8a6 6 0 1 0-12 0c0 7-3 8-3 8h18s-3-1-3-8" stroke-linecap="round" stroke-linejoin="round" />
            <path d="M13.7 21a2 2 0 0 1-3.4 0" stroke-linecap="round" />
          </svg>
          <span class="bell-dot" aria-hidden="true" />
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
      <aside v-if="showSidebar" class="sidebar" aria-label="分区导航">
        <div class="nav-items">
          <router-link
            v-for="item in sideItems"
            :key="item.to"
            :to="item.to"
            class="nav-item"
            :class="{ active: isActive(item.to) }"
          >
            <span class="nav-icon" v-html="ICONS[item.icon]" />
            {{ item.label }}
          </router-link>
        </div>

        <div class="sidebar-foot" :class="{ 'is-live': envLive }">
          <div class="env-title">
            <span class="env-dot" :class="{ 'is-live': envLive }" aria-hidden="true" />
            <span class="env-name">SimNow仿真</span>
            <span class="env-mode">仿真</span>
          </div>
          <p class="env-desc">默认渠道</p>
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
  --side-w: 224px;
  --brand: #2e5cf6;
  min-height: 100%;
  background: var(--bg-1);
  color: var(--text-1);
}

.topbar {
  position: sticky;
  top: 0;
  z-index: 30;
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto minmax(0, 1fr);
  align-items: center;
  height: var(--desk-topbar-h);
  padding: 0 16px;
  background: linear-gradient(90deg, #2e5cf6 0%, #2551e8 55%, #1f47d8 100%);
  box-shadow: 0 2px 10px rgba(20, 46, 150, 0.28);
  color: #fff;
}

.brand {
  display: flex;
  align-items: center;
  justify-content: center;
  justify-self: center;
  grid-column: 2;
  padding: 0 12px;
  z-index: 1;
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
  align-items: center;
  justify-self: start;
  grid-column: 1;
  gap: 2px;
  min-width: 0;
  overflow-x: auto;
  margin-right: 8px;
}

.top-nav a {
  position: relative;
  display: inline-flex;
  align-items: center;
  gap: 8px;
  height: 36px;
  padding: 0 14px;
  border-radius: 8px;
  font-size: 14px;
  font-weight: 500;
  color: rgba(255, 255, 255, 0.9);
  white-space: nowrap;
  transition: background 0.15s ease, color 0.15s ease;
}

.top-nav a :deep(svg) {
  width: 18px;
  height: 18px;
  flex-shrink: 0;
}

.top-nav a:hover {
  background: rgba(255, 255, 255, 0.12);
  color: #fff;
}

.top-nav a.home-item {
  background: rgba(255, 255, 255, 0.14);
}

.top-nav a.home-item:hover {
  background: rgba(255, 255, 255, 0.2);
}

.top-nav a.active {
  background: rgba(255, 255, 255, 0.2);
  color: #fff;
}

.top-nav a.active::after {
  content: '';
  position: absolute;
  left: 12px;
  right: 12px;
  bottom: -7px;
  height: 2px;
  border-radius: 2px 2px 0 0;
  background: #fff;
}

.top-nav .divider {
  width: 1px;
  height: 18px;
  margin: 0 8px;
  background: rgba(255, 255, 255, 0.3);
  flex-shrink: 0;
}

.top-right {
  display: flex;
  align-items: center;
  justify-self: end;
  grid-column: 3;
  gap: 10px;
  margin-left: 8px;
}

.icon-btn {
  position: relative;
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

.bell-dot {
  position: absolute;
  top: 6px;
  right: 7px;
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: #ff5a5a;
  box-shadow: 0 0 0 2px rgba(37, 81, 232, 0.9);
}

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
  padding: 12px 12px 18px;
  background: var(--bg-2);
  border-right: 1px solid var(--border);
  color: var(--text-2);
}

.nav-items {
  display: flex;
  flex-direction: column;
  min-height: 0;
  overflow: auto;
  flex: 1;
}

.nav-item {
  position: relative;
  display: flex;
  align-items: center;
  gap: 10px;
  height: 48px;
  margin: 2px 0;
  padding: 0 16px;
  border-radius: 6px;
  font-size: 14px;
  color: var(--text-2);
  overflow: hidden;
  transition: background-color 0.15s ease, color 0.15s ease;
}

.nav-item :deep(svg) {
  width: 18px;
  height: 18px;
  flex-shrink: 0;
  color: var(--item-icon, #64748b);
}

.nav-items .nav-item:nth-child(4n + 1) { --item-icon: #0ea5e9; }
.nav-items .nav-item:nth-child(4n + 2) { --item-icon: #14b8a6; }
.nav-items .nav-item:nth-child(4n + 3) { --item-icon: #f59e0b; }
.nav-items .nav-item:nth-child(4n + 4) { --item-icon: #8b5cf6; }

.nav-item:hover {
  background: var(--bg-hover);
  color: var(--text-1);
}

.nav-item.active {
  background: rgba(46, 92, 246, 0.12);
  color: var(--brand);
  font-weight: 600;
}

.nav-item.active :deep(svg) {
  color: var(--brand);
}

.nav-item.active::before {
  content: '';
  position: absolute;
  left: 0;
  top: 50%;
  width: 3px;
  height: 60%;
  border-radius: 0 3px 3px 0;
  background: var(--brand);
  transform: translateY(-50%);
}

.sidebar-foot {
  margin-top: auto;
  padding: 12px 14px;
  border-radius: 10px;
  border: 1px solid rgba(46, 92, 246, 0.16);
  background: linear-gradient(135deg, rgba(46, 92, 246, 0.08), rgba(20, 184, 166, 0.06));
}

.env-title {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 13px;
  font-weight: 600;
  color: var(--text-1);
}

.env-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: #22c55e;
  box-shadow: 0 0 0 3px rgba(34, 197, 94, 0.15);
  flex-shrink: 0;
}

.env-dot.is-live {
  background: #ef4444;
  box-shadow: 0 0 0 3px rgba(239, 68, 68, 0.18);
}

.env-name { min-width: 0; }
.env-mode {
  margin-left: auto;
  font-size: 11px;
  font-weight: 500;
  color: var(--text-3);
}

.env-desc {
  margin: 6px 0 0;
  font-size: 11px;
  line-height: 1.5;
  color: var(--text-3);
}

.sidebar-foot.is-live {
  border-color: rgba(239, 68, 68, 0.22);
  background: linear-gradient(135deg, rgba(239, 68, 68, 0.1), rgba(249, 115, 22, 0.06));
}

.main {
  flex: 1;
  min-width: 0;
  display: flex;
  flex-direction: column;
  padding: 20px 24px 32px;
  background: var(--bg-1);
  color: var(--text-1);
  min-height: calc(100vh - var(--desk-topbar-h));
}

.page-head { margin-bottom: 14px; flex-shrink: 0; }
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

@media (max-width: 960px) {
  .brand-wordmark { height: 20px; max-width: 120px; }
  .top-nav a { padding: 0 10px; }
  .user-name { display: none; }
  .sidebar { display: none; }
}
</style>
