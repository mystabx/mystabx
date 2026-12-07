<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { fetchStudioHealth } from '@/shared/api/studio'
import { useThemeStore } from '@/stores/theme'

const theme = useThemeStore()
const health = ref<string>('checking…')
const brandWordmark = computed(() =>
  theme.theme === 'dark' ? '/brand/wordmark-light.png' : '/brand/wordmark-dark.png',
)

onMounted(async () => {
  try {
    const data = await fetchStudioHealth()
    health.value = `${data.service} · ${data.status}`
  } catch {
    health.value = 'studio API offline（待启动）'
  }
})
</script>

<template>
  <div class="wd">
    <header class="wd-top">
      <div class="wd-brand">
        <img class="wd-brand-icon" src="/brand/icon.png" alt="" />
        <div class="wd-brand-copy">
          <img class="wd-brand-wordmark" :src="brandWordmark" alt="mystabx" />
          <span>量化交易台 · Futures Desk</span>
        </div>
      </div>
      <div class="wd-env">
        <span class="wd-env-label">交易环境</span>
        <span class="wd-env-pill"><i class="wd-dot" />SimNow 仿真 · PAPER</span>
      </div>
    </header>

    <div class="wd-grid">
      <section class="wd-card">
        <h3>平台状态</h3>
        <p>Vue 壳已对齐参考交易台布局：顶栏分区 + 侧栏模块入口。</p>
        <p class="muted">Studio API：{{ health }}</p>
      </section>
      <section class="wd-card">
        <h3>快捷入口</h3>
        <ul>
          <li>交易中心 → 盯盘 / 行情缓冲 / 仿真 / 风控</li>
          <li>策略中心 → 研究工作室 / 策略编辑 / 回测</li>
          <li>系统管理 → 用户 · 角色 · 菜单 · 审计</li>
        </ul>
      </section>
      <section class="wd-card">
        <h3>边界提醒</h3>
        <p>前端只连接 Monitor / Studio API，不直连 CTP；关掉浏览器不影响 Runtime 与 Guardian。</p>
      </section>
    </div>
  </div>
</template>

<style scoped>
.wd {
  display: grid;
  gap: 16px;
}
.wd-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  padding: 16px 18px;
  border-radius: 12px;
  background: linear-gradient(135deg, rgba(46, 92, 246, 0.1), rgba(20, 184, 166, 0.06));
  border: 1px solid rgba(46, 92, 246, 0.14);
}
.wd-brand {
  display: flex;
  align-items: center;
  gap: 12px;
}
.wd-brand-icon {
  display: block;
  width: 40px;
  height: 40px;
  border-radius: 10px;
  object-fit: contain;
  background: #fff;
  border: 1px solid rgba(46, 92, 246, 0.16);
}
.wd-brand-copy {
  display: grid;
  gap: 2px;
}
.wd-brand-wordmark {
  display: block;
  height: 22px;
  width: auto;
  max-width: 180px;
  object-fit: contain;
}
.wd-brand-copy span,
.wd-env-label,
.muted {
  color: #98a1b2;
  font-size: 12px;
}
.wd-env {
  display: flex;
  align-items: center;
  gap: 10px;
}
.wd-env-pill {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  height: 32px;
  padding: 0 12px;
  border-radius: 999px;
  background: #fff;
  border: 1px solid #e9edf4;
  font-size: 13px;
  font-weight: 600;
}
.wd-dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: #22c55e;
  box-shadow: 0 0 0 3px rgba(34, 197, 94, 0.15);
}
.wd-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
.wd-card {
  padding: 16px;
  border-radius: 12px;
  background: #fff;
  border: 1px solid #e9edf4;
}
.wd-card h3 {
  margin: 0 0 8px;
  font-size: 15px;
}
.wd-card p,
.wd-card li {
  margin: 0;
  font-size: 13px;
  line-height: 1.65;
  color: #4b5563;
}
.wd-card ul {
  margin: 0;
  padding-left: 18px;
  display: grid;
  gap: 6px;
}
@media (max-width: 960px) {
  .wd-grid {
    grid-template-columns: 1fr;
  }
  .wd-top {
    flex-direction: column;
    align-items: flex-start;
  }
}
:global([data-theme='dark']) .wd-top {
  background: linear-gradient(135deg, rgba(46, 92, 246, 0.18), rgba(20, 184, 166, 0.08));
  border-color: rgba(96, 165, 250, 0.2);
}
:global([data-theme='dark']) .wd-brand-icon {
  background: #0f172a;
  border-color: rgba(148, 163, 184, 0.2);
}
:global([data-theme='dark']) .wd-env-pill,
:global([data-theme='dark']) .wd-card {
  background: #111827;
  border-color: rgba(148, 163, 184, 0.16);
  color: #e2e8f0;
}
:global([data-theme='dark']) .wd-card p,
:global([data-theme='dark']) .wd-card li {
  color: #94a3b8;
}
</style>
