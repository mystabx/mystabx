<script setup lang="ts">
import { onMounted, reactive, ref } from 'vue'
import {
  fetchWorkspaceSettings,
  saveWorkspaceSettings,
  type WorkspaceSettings,
} from '@/shared/api/admin'

const form = reactive<WorkspaceSettings>({
  data_root: './data',
  monitor_url: 'http://127.0.0.1:8787',
  studio_api_url: 'http://127.0.0.1:8000',
})
const error = ref('')
const saved = ref(false)
const saving = ref(false)

onMounted(async () => {
  try {
    Object.assign(form, await fetchWorkspaceSettings())
  } catch {
    error.value = '读取系统设置失败，请确认 Studio API 已启动'
  }
})

async function onSubmit() {
  saving.value = true
  saved.value = false
  error.value = ''
  try {
    Object.assign(form, await saveWorkspaceSettings({ ...form }))
    saved.value = true
  } catch {
    error.value = '保存系统设置失败'
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <form class="card panel" @submit.prevent="onSubmit">
    <p class="muted">工作区路径、Monitor 与 Studio API 地址。保存调用 PUT /v1/settings/workspace，只改本进程副本。</p>
    <div class="form-grid">
      <div class="field">
        <label>数据根 data_root</label>
        <input class="input" v-model="form.data_root" />
      </div>
      <div class="field">
        <label>Monitor 地址</label>
        <input class="input" v-model="form.monitor_url" />
      </div>
      <div class="field full">
        <label>Studio API</label>
        <input class="input" v-model="form.studio_api_url" />
      </div>
    </div>
    <div class="actions">
      <button class="btn btn-primary btn-sm" type="submit" :disabled="saving">保存</button>
      <span v-if="saved" class="muted">已保存</span>
      <span v-if="error" class="err">{{ error }}</span>
    </div>
  </form>
</template>

<style scoped>
.panel { padding: 16px; display: grid; gap: 14px; }
.actions { display: flex; align-items: center; gap: 10px; }
.err { color: var(--danger); font-size: 12px; }
</style>
