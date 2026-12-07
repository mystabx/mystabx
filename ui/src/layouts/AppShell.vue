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

type NavItem = { to: string; label: string; icon: string }
type NavSection = {
  key: string
  label: string
  to: string
  icon: string
  home?: boolean
  items: NavItem[]
}

const sections: NavSection[] = [
  {
    key: 'workbench',
    label: '工作台',
    to: '/workbench',
    icon: 'home',
    home: true,
    items: [],
  },
  {
    key: 'trade',
    label: '交易中心',
    to: '/watch',
    icon: 'chart',
    items: [
      { to: '/watch', label: '盯盘', icon: 'chart' },
      { to: '/market', label: '行情缓冲', icon: 'activity' },
      { to: '/sim', label: '仿真交易', icon: 'swap' },
      { to: '/risk', label: '风控预检', icon: 'shield' },
    ],
  },
  {
    key: 'strategy',
    label: '策略中心',
    to: '/studio',
    icon: 'flask',
    items: [
      { to: '/studio', label: '研究工作室', icon: 'flask' },
      { to: '/strategy', label: '策略编辑', icon: 'terminal' },
      { to: '/backtest', label: '历史回测', icon: 'history' },
    ],
  },
  {
    key: 'system',
    label: '系统管理',
    to: '/system/users',
    icon: 'gear',
    items: [
      { to: '/system/users', label: '用户管理', icon: 'users' },
      { to: '/system/roles', label: '角色管理', icon: 'shield' },
      { to: '/system/permissions', label: '权限管理', icon: 'list' },
      { to: '/system/menus', label: '菜单管理', icon: 'layers' },
      { to: '/system/audit', label: '审计日志', icon: 'file' },
      { to: '/system/fields', label: '字段管理', icon: 'sliders' },
    ],
  },
]

const activeSection = computed(() => {
  const path = route.path
  if (path.startsWith('/system')) return sections.find((s) => s.key === 'system')!
  if (path.startsWith('/studio') || path.startsWith('/strategy') || path.startsWith('/backtest')) {
    return sections.find((s) => s.key === 'strategy')!
  }
  if (path.startsWith('/watch') || path.startsWith('/market') || path.startsWith('/sim') || path.startsWith('/risk')) {
    return sections.find((s) => s.key === 'trade')!
  }
  return sections.find((s) => s.key === 'workbench')!
})

const showSidebar = computed(() => activeSection.value.items.length > 0)
const title = computed(() => (route.meta.title as string) || activeSection.value.label)
const subtitle = computed(() => (route.meta.subtitle as string) || '')
const avatarLetter = computed(() => (auth.user?.displayName || auth.user?.username || 'U').slice(0, 1).toUpperCase())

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
      <router-link class="brand" to="/workbench" aria-label="mystabx">
        <span class="brand-mark">
          <img class="brand-wordmark" src="/brand/wordmark-light.png" alt="mystabx" />
        </span>
      </router-link>

      <nav class="top-nav" aria-label="主导航">
        <template v-for="section in sections" :key="section.key">
          <router-link
            :to="section.to"
            :class="[
              { active: activeSection.key === section.key, 'home-item': section.home },
            ]"
          >
            <span class="nav-ico" aria-hidden="true">
              <svg v-if="section.icon === 'home'" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7">
                <path d="m3 10 9-7 9 7v10a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1V10Z" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
              <svg v-else-if="section.icon === 'chart'" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7">
                <path d="M3 17l5-5 4 3 6-7" stroke-linecap="round" stroke-linejoin="round" />
                <path d="M3 21h18" stroke-linecap="round" />
              </svg>
              <svg v-else-if="section.icon === 'flask'" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7">
                <path d="M9 3h6M10 3v6l-5 9a1 1 0 0 0 .9 1.5h12.2A1 1 0 0 0 19 18l-5-9V3" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
              <svg v-else viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7">
                <circle cx="12" cy="12" r="3" />
                <path d="M19.4 15a1.7 1.7 0 0 0 .34 1.87l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.7 1.7 0 0 0-1.87-.34 1.7 1.7 0 0 0-1 1.55V21a2 2 0 1 1-4 0v-.09a1.7 1.7 0 0 0-1.11-1.55 1.7 1.7 0 0 0-1.87.34l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.7 1.7 0 0 0 4.6 15a1.7 1.7 0 0 0-1.55-1H3a2 2 0 1 1 0-4h.09a1.7 1.7 0 0 0 1.55-1.11 1.7 1.7 0 0 0-.34-1.87l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.7 1.7 0 0 0 9 4.6a1.7 1.7 0 0 0 1-1.55V3a2 2 0 1 1 4 0v.09a1.7 1.7 0 0 0 1 1.55 1.7 1.7 0 0 0 1.87-.34l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.7 1.7 0 0 0-.34 1.87V9a1.7 1.7 0 0 0 1.55 1H21a2 2 0 1 1 0 4h-.09a1.7 1.7 0 0 0-1.51 1Z" stroke-linecap="round" stroke-linejoin="round" />
              </svg>
            </span>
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
      <aside v-if="showSidebar" class="sidebar">
        <div class="nav-items">
          <router-link
            v-for="(item, index) in activeSection.items"
            :key="item.to"
            :to="item.to"
            class="nav-item"
            :class="{ active: isActive(item.to) }"
            :style="{ '--item-icon': ['#0ea5e9', '#14b8a6', '#f59e0b', '#8b5cf6'][index % 4] }"
          >
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true">
              <path d="M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01" stroke-linecap="round" />
            </svg>
            {{ item.label }}
          </router-link>
        </div>

        <div class="sidebar-foot">
          <div class="env-title">
            <span class="env-dot" aria-hidden="true" />
            <span class="env-name">{{ auth.user?.mode === 'solo' ? 'Solo 本地' : '机构演示' }}</span>
            <span class="env-mode">PAPER</span>
          </div>
          <p class="env-desc">Monitor :8800 · 默认仿真环境</p>
        </div>
      </aside>

      <main class="main">
        <div v-if="showSidebar" class="page-head">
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
  --desk-brand: #2e5cf6;
  min-height: 100%;
  background: #f4f6fa;
  color: #1f2937;
}

.desk[data-theme-skin],
:global([data-theme='dark']) .desk {
  background: #0b1220;
  color: #e2e8f0;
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
  justify-content: center;
  width: 220px;
  padding: 0 10px;
  flex-shrink: 0;
  color: #fff;
}

.brand-mark {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  height: 34px;
  padding: 4px 10px;
  border-radius: 8px;
  background: #fff;
  box-shadow: 0 1px 0 rgba(15, 23, 42, 0.06);
}

.brand-wordmark {
  display: block;
  height: 22px;
  width: auto;
  max-width: 168px;
  object-fit: contain;
}

.top-nav {
  display: flex;
  align-items: center;
  gap: 2px;
  margin-left: 12px;
  min-width: 0;
  overflow-x: auto;
}

.top-nav a {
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

.top-nav a:hover {
  background: rgba(255, 255, 255, 0.12);
  color: #fff;
}

.top-nav a.home-item {
  background: rgba(255, 255, 255, 0.14);
}

.top-nav a.active {
  background: rgba(255, 255, 255, 0.2);
  color: #fff;
}

.top-nav .nav-ico {
  display: inline-flex;
  width: 18px;
  height: 18px;
}

.top-nav .nav-ico svg {
  width: 18px;
  height: 18px;
}

.top-nav .divider {
  width: 1px;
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

.icon-btn:hover {
  background: rgba(255, 255, 255, 0.16);
}

.icon-btn svg {
  width: 18px;
  height: 18px;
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

.user:hover {
  background: rgba(255, 255, 255, 0.12);
}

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

.user-name {
  font-size: 13px;
  color: #fff;
}

.user-chevron {
  width: 13px;
  height: 13px;
  opacity: 0.9;
}

.user-chevron svg {
  width: 13px;
  height: 13px;
}

.user-menu {
  position: absolute;
  top: calc(100% + 6px);
  right: 0;
  display: none;
  min-width: 132px;
  padding: 6px;
  border-radius: 8px;
  background: #fff;
  box-shadow: 0 12px 32px rgba(15, 23, 42, 0.18);
  color: #1f2937;
}

.user-menu.open {
  display: block;
}

.user-menu button {
  width: 100%;
  padding: 8px 10px;
  border: none;
  border-radius: 6px;
  background: transparent;
  font-size: 13px;
  text-align: left;
  color: #1f2937;
  cursor: pointer;
}

.user-menu button:hover {
  background: #f1f5f9;
}

.shell {
  display: flex;
  min-height: calc(100vh - var(--desk-topbar-h));
}

.sidebar {
  position: sticky;
  top: var(--desk-topbar-h);
  display: flex;
  flex-direction: column;
  flex: 0 0 224px;
  width: 224px;
  height: calc(100vh - var(--desk-topbar-h));
  padding: 12px 12px 18px;
  overflow: auto;
  background: #fff;
  border-right: 1px solid #e9edf4;
}

:global([data-theme='dark']) .sidebar {
  background: #111827;
  border-right-color: rgba(148, 163, 184, 0.16);
}

.nav-items {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.nav-item {
  position: relative;
  display: flex;
  align-items: center;
  gap: 10px;
  height: 48px;
  margin: 2px 8px;
  padding: 0 16px;
  border-radius: 6px;
  font-size: 14px;
  color: #4b5563;
  transition: background-color 0.15s ease, color 0.15s ease;
}

.nav-item svg {
  width: 18px;
  height: 18px;
  flex-shrink: 0;
  color: var(--item-icon, #64748b);
}

.nav-item:hover {
  background: #f8fafc;
  color: #1f2937;
}

.nav-item.active {
  background: #eff6ff;
  color: var(--desk-brand);
  font-weight: 600;
}

.nav-item.active svg {
  color: var(--desk-brand);
}

.nav-item.active::before {
  content: '';
  position: absolute;
  left: 0;
  top: 50%;
  width: 3px;
  height: 60%;
  border-radius: 0 3px 3px 0;
  background: var(--desk-brand);
  transform: translateY(-50%);
}

:global([data-theme='dark']) .nav-item {
  color: #94a3b8;
}

:global([data-theme='dark']) .nav-item:hover {
  background: rgba(148, 163, 184, 0.08);
  color: #e2e8f0;
}

:global([data-theme='dark']) .nav-item.active {
  background: rgba(46, 92, 246, 0.18);
  color: #93c5fd;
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
}

.env-dot {
  width: 7px;
  height: 7px;
  border-radius: 50%;
  background: #22c55e;
  box-shadow: 0 0 0 3px rgba(34, 197, 94, 0.15);
  flex-shrink: 0;
}

.env-mode {
  margin-left: auto;
  font-size: 11px;
  color: #2e5cf6;
  background: rgba(46, 92, 246, 0.1);
  border-radius: 999px;
  padding: 2px 8px;
}

.env-desc {
  margin-top: 6px;
  font-size: 11px;
  line-height: 1.5;
  color: #98a1b2;
}

.main {
  flex: 1;
  min-width: 0;
  padding: 20px 24px 32px;
}

.page-head {
  margin-bottom: 14px;
}

.page-head h1 {
  margin: 0;
  font-size: 20px;
  font-weight: 600;
}

.page-head p {
  margin: 4px 0 0;
  color: #98a1b2;
  font-size: 12px;
}

.content {
  min-height: 0;
}

.view-workbench .main {
  padding: 20px 24px 32px;
}

@media (max-width: 900px) {
  .brand {
    width: auto;
    padding-left: 12px;
  }
  .brand-mark {
    padding: 4px 8px;
  }
  .brand-wordmark {
    height: 18px;
    max-width: 120px;
  }
  .user-name {
    display: none;
  }
}
</style>
