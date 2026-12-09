<script setup lang="ts">
import { RouterLink, RouterView, useRoute } from "vue-router";

const route = useRoute();
</script>

<template>
  <div class="page">
    <main class="content">
      <div class="backend-pane settings-pane">
        <header class="set-top">
          <div class="set-title">
            <p class="set-kicker">系统 System</p>
            <h1>设置</h1>
          </div>
          <nav class="set-tabs" aria-label="设置分区">
            <RouterLink :to="{ name: 'backend-settings-environments' }">环境管理</RouterLink>
            <RouterLink :to="{ name: 'backend-settings-data' }">数据配置</RouterLink>
          </nav>
        </header>
        <RouterView :key="String(route.name || '')" />
      </div>
    </main>
  </div>
</template>

<style scoped>
.settings-pane {
  overflow: auto;
  padding: 10px 12px 18px;
  gap: 8px;
  background: var(--bg);
}

.set-top {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 12px;
  padding: 2px 2px 8px;
  border-bottom: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  flex: none;
}

.set-kicker {
  margin: 0;
  font-size: 10px;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--faint);
}

.set-title h1 {
  margin: 1px 0 0;
  font-size: 16px;
  font-weight: 700;
  letter-spacing: 0;
}

.set-tabs {
  display: flex;
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  border-radius: var(--r-sm);
  overflow: hidden;
  background: var(--sunken);
}

.set-tabs a {
  padding: 5px 12px;
  font-size: 12.5px;
  font-weight: 650;
  color: var(--muted);
  text-decoration: none;
}

.set-tabs a.router-link-active {
  background: var(--surface);
  color: var(--ink);
  box-shadow: inset 0 -2px 0 var(--accent);
}

.set-tabs a:hover {
  color: var(--ink);
}
</style>
