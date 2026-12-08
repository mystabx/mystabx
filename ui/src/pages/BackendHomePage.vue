<script setup lang="ts">
import { computed } from "vue";
import { RouterLink } from "vue-router";
import { useAuth } from "../composables/useAuth";
import { loadStoredTier, tierById } from "../api/membership";

const { user, isSignedIn } = useAuth();
const tierName = computed(() => tierById(loadStoredTier()).name);
</script>

<template>
  <div class="page">
    <main class="content backend-home">
      <p class="hero-kicker">量化平台演示 · stub</p>
      <h1>后台首页</h1>
      <p class="lede">
        这是登录后的<strong>量化平台演示</strong>后台入口占位（
        <code>#/backend/home</code>
        ）。真实交易台 / 风控台后续按产品设计接入；当前仅验证
        <code>useAuth</code>
        登录态门禁。
      </p>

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

      <p class="bh-back">
        <RouterLink :to="{ name: 'home' }">← 返回知识首页</RouterLink>
      </p>
    </main>
  </div>
</template>

<style scoped>
.backend-home {
  padding: 28px var(--gutter) 48px;
  max-width: 720px;
}

.backend-home h1 {
  font-family: var(--font-display);
  font-size: clamp(1.6rem, 2.4vw, 2rem);
  letter-spacing: -0.02em;
  margin: 6px 0 12px;
}

.lede {
  color: var(--ink-2);
  line-height: 1.55;
  font-size: 14.5px;
  margin: 0 0 20px;
}

.lede code {
  font-family: var(--font-code);
  font-size: 12.5px;
  background: var(--code-bg);
  padding: 1px 5px;
  border-radius: 4px;
}

.bh-card {
  border: 1px solid color-mix(in srgb, var(--rule) 80%, transparent);
  border-radius: calc(var(--r-md) + 2px);
  background: color-mix(in srgb, var(--surface) 88%, var(--sunken));
  padding: 16px 18px;
}

.bh-card h2 {
  margin: 0 0 12px;
  font-size: 14px;
  font-weight: 700;
}

.bh-dl {
  margin: 0;
  display: grid;
  gap: 10px;
}

.bh-dl > div {
  display: grid;
  grid-template-columns: 88px 1fr;
  gap: 8px;
  font-size: 13px;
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

.bh-back {
  margin: 20px 0 0;
  font-size: 13px;
}

.bh-back a {
  color: var(--accent);
  text-decoration: none;
  font-weight: 600;
}

.bh-back a:hover {
  text-decoration: underline;
}
</style>
