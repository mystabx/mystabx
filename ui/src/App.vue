<script setup lang="ts">
import { onMounted, ref } from "vue";

type Health = {
  ok?: boolean;
  service?: string;
  impl?: string;
  version?: string;
  env?: string;
  note?: string;
  error?: string;
};

const health = ref<Health | null>(null);
const status = ref<"loading" | "ok" | "error">("loading");
const detail = ref("");

onMounted(async () => {
  try {
    const res = await fetch("/api/health");
    const body = (await res.json()) as Health;
    health.value = body;
    if (res.ok && body.ok) {
      status.value = "ok";
      detail.value = `${body.service ?? "api"} · ${body.impl ?? "?"} · ${body.version ?? "?"}`;
    } else {
      status.value = "error";
      detail.value = body.error ?? `HTTP ${res.status}`;
    }
  } catch (err) {
    status.value = "error";
    detail.value = err instanceof Error ? err.message : String(err);
  }
});
</script>

<template>
  <main class="shell">
    <h1 class="brand">mystabx</h1>
    <p class="lede">本地开发栈：Vue 3 UI ↔ API（/api/health）</p>

    <section class="panel" aria-live="polite">
      <div class="row">
        <span class="label">API</span>
        <span class="value" :class="status === 'ok' ? 'ok' : status === 'error' ? 'bad' : ''">
          {{ status === "loading" ? "检查中…" : status === "ok" ? "健康" : "不可用" }}
        </span>
      </div>
      <div class="row" v-if="health?.env">
        <span class="label">环境</span>
        <span>{{ health.env }}</span>
      </div>
      <div class="row" v-if="detail">
        <span class="label">详情</span>
        <span>{{ detail }}</span>
      </div>
    </section>

    <p class="meta">
      开发代理：<code>/api</code> → <a href="http://127.0.0.1:8080/api/health">127.0.0.1:8080</a>
    </p>
  </main>
</template>
