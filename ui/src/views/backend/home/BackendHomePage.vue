<script setup lang="ts">
import { computed } from "vue";
import { RouterLink } from "vue-router";
import { useAuth } from "../../../composables/useAuth";
import { loadStoredTier, tierById } from "../../../api/membership";

const { user, isSignedIn } = useAuth();
const tierName = computed(() => tierById(loadStoredTier()).name);
</script>

<template>
  <div class="page">
    <main class="content">
      <div class="backend-pane bh-home">
        <section class="bh-card" aria-label="当前会话">
          <h2>当前会话</h2>
          <dl class="bh-dl">
            <div>
              <dt>状态</dt>
              <dd>{{ isSignedIn ? "已登录" : "游客" }}</dd>
            </div>
            <div>
              <dt>用户</dt>
              <dd>{{ user?.displayName || "—" }}</dd>
            </div>
            <div>
              <dt>邮箱</dt>
              <dd>{{ user?.email || "—" }}</dd>
            </div>
            <div>
              <dt>会员档位</dt>
              <dd>{{ tierName }}</dd>
            </div>
          </dl>
        </section>

        <section class="bh-card bh-shortcuts" aria-label="快捷入口">
          <h2>快捷入口</h2>
          <p class="bh-shortcut-row">
            <RouterLink :to="{ name: 'backend-watchlist' }">自选</RouterLink>
            <span class="bh-sep">·</span>
            <RouterLink :to="{ name: 'backend-markets' }">行情</RouterLink>
            <span class="bh-sep">·</span>
            <RouterLink :to="{ name: 'backend-data' }">数据</RouterLink>
            <span class="bh-sep">·</span>
            <RouterLink :to="{ name: 'backend-trading' }">交易台</RouterLink>
            <span class="bh-sep">·</span>
            <RouterLink :to="{ name: 'backend-portfolio' }">组合</RouterLink>
          </p>
        </section>
      </div>
    </main>
  </div>
</template>

<style scoped>
.bh-home {
  gap: 12px;
}

.bh-card {
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  border-radius: var(--r-sm);
  background: color-mix(in srgb, var(--surface) 88%, var(--sunken));
  padding: 16px 18px;
  width: 100%;
  max-width: none;
  flex: none;
}

.bh-card h2 {
  margin: 0 0 12px;
  font-size: 14px;
  font-weight: 700;
}

.bh-dl {
  margin: 0;
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
  gap: 12px 20px;
}

.bh-dl > div {
  display: grid;
  grid-template-columns: 72px 1fr;
  gap: 8px;
  font-size: 13px;
  align-items: baseline;
}

.bh-dl dt {
  color: var(--muted);
  font-weight: 550;
}

.bh-dl dd {
  margin: 0;
  color: var(--ink);
  font-weight: 600;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.bh-shortcut-row {
  margin: 0;
  font-size: 13.5px;
  font-weight: 650;
}

.bh-shortcut-row a {
  color: var(--accent);
  text-decoration: none;
}

.bh-shortcut-row a:hover {
  text-decoration: underline;
}

.bh-sep {
  color: var(--faint);
  margin: 0 6px;
  font-weight: 500;
}
</style>
