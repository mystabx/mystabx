<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import { fetchRiskSettings, saveRiskSettings, type RiskSettings } from '@/shared/api/admin'

const form = reactive<RiskSettings>({
  max_order_volume: 5,
  max_daily_loss: 50000,
  on_disconnect: 'flatten_only',
})
const error = ref('')
const saved = ref(false)
const saving = ref(false)

onMounted(async () => {
  try {
    Object.assign(form, await fetchRiskSettings())
  } catch {
    error.value = '读取风控预检失败，请确认 Studio API 已启动'
  }
})

async function onSubmit() {
  saving.value = true
  saved.value = false
  error.value = ''
  try {
    Object.assign(form, await saveRiskSettings({ ...form }))
    saved.value = true
  } catch {
    error.value = '保存风控预检失败'
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <form class="card panel" @submit.prevent="onSubmit">
    <p class="muted">
      对应架构 Guardian 限额：最大手数、日内亏损、断线只平不开。此处是 Studio 预检副本，不写 C++ Runtime，也不能绕过 Guardian。
    </p>
    <div class="form-grid">
      <div class="field">
        <label>最大手数 max_order_volume</label>
        <input class="input" type="number" min="1" step="1" v-model.number="form.max_order_volume" />
      </div>
      <div class="field">
        <label>日内亏损上限 max_daily_loss</label>
        <input class="input" type="number" min="0" step="1" v-model.number="form.max_daily_loss" />
      </div>
      <div class="field full">
        <label>断线行为 on_disconnect</label>
        <select class="select" v-model="form.on_disconnect">
          <option value="flatten_only">flatten_only · 只平不开</option>
          <option value="reject_new">reject_new · 拒绝新单</option>
        </select>
      </div>
    </div>
    <div class="actions">
      <button class="btn btn-primary btn-sm" type="submit" :disabled="saving">保存预检</button>
      <span v-if="saved" class="muted">已写入 Studio 预检副本</span>
      <span v-if="error" class="err">{{ error }}</span>
    </div>
  </form>
</template>

<style scoped>
.panel { padding: 16px; display: grid; gap: 14px; }
.actions { display: flex; align-items: center; gap: 10px; }
.err { color: var(--danger); font-size: 12px; }
</style>
