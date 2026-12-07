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
        <p>Vue 壳对齐 Stabx 参考：顶栏五分区 + 分区侧栏；MYSTABX 字标居中于左侧 Logo 槽。</p>
        <p class="muted">Studio API：{{ health }}</p>
      </section>
      <section class="wd-card">
        <h3>快捷入口</h3>
        <ul>
          <li>交易中心 → 行情中心 / 交易终端 / 持仓与资金 / 委托与成交</li>
          <li>策略中心 → 策略实验室 / 回测分析 / 参数优化 / 组合管理</li>
          <li>数据中心 → 渠道管理 / 合约信息 / 交易日历 / 对账 / 复盘</li>
          <li>系统管理 → 用户 / 风控 / 日志 / 设置 / 合规 / 压测</li>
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
  align-content: start;
  gap: 16px;
}
.wd-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  align-self: start;
  gap: 16px;
  padding: 14px 16px;
  border-radius: 12px;
  background: var(--accent-soft);
  border: 1px solid var(--accent-line);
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
  background: var(--bg-2);
  border: 1px solid var(--border);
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
  color: var(--text-3);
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
  background: var(--bg-2);
  border: 1px solid var(--border);
  font-size: 13px;
  font-weight: 600;
  color: var(--text-1);
}
.wd-dot {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: var(--ok);
  box-shadow: 0 0 0 3px color-mix(in srgb, var(--ok) 20%, transparent);
}
.wd-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 14px;
}
.wd-card {
  padding: 16px;
  border-radius: 12px;
  background: var(--bg-2);
  border: 1px solid var(--border);
  color: var(--text-1);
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
  color: var(--text-2);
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
</style>
