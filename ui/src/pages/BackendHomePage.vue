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
      <p class="hero-kicker">量化平台演示 · 后台</p>
      <h1>工作台</h1>
      <p class="lede">
        这里是<strong>量化平台演示</strong>（后台）工作台（
        <code>#/backend/home</code>
        ）。与<strong>知识平台</strong>（门户）共用
        <code>AppShell</code>
        ，侧栏为<strong>固定菜单</strong>（§12：交易 / 研究 / 系统），不读
        <code>docs/</code>
        。顶栏「量化平台演示」在门户以<strong>新标签</strong>打开本页。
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

      <section class="bh-card bh-shortcuts" aria-label="快捷入口">
        <h2>快捷入口</h2>
        <p class="bh-shortcut-row">
          <RouterLink :to="{ name: 'backend-markets' }">行情</RouterLink>
          <span class="bh-sep">·</span>
          <RouterLink :to="{ name: 'backend-trading' }">交易台</RouterLink>
          <span class="bh-sep">·</span>
          <RouterLink :to="{ name: 'backend-portfolio' }">组合</RouterLink>
        </p>
      </section>

      <p class="bh-back">
        <RouterLink :to="{ name: 'home' }">← 返回知识平台门户</RouterLink>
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

.bh-shortcuts {
  margin-top: 14px;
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
