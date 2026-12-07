<script setup lang="ts">
defineProps<{ title?: string; message: string }>()
const emit = defineEmits<{ confirm: []; cancel: [] }>()
</script>

<template>
  <div class="modal-mask" @click.self="emit('cancel')">
    <div class="modal" style="width:min(420px,100%)">
      <div class="modal-header">
        <strong>{{ title || '确认操作' }}</strong>
        <button class="modal-close" type="button" aria-label="关闭" @click="emit('cancel')">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path d="M6 6l12 12M18 6 6 18" stroke-linecap="round" />
          </svg>
        </button>
      </div>
      <div class="modal-body">
        <p style="margin:0;color:var(--text-2)">{{ message }}</p>
      </div>
      <div class="modal-footer">
        <button class="btn btn-ghost" type="button" @click="emit('cancel')">取消</button>
        <button class="btn btn-danger" type="button" @click="emit('confirm')">删除</button>
      </div>
    </div>
  </div>
</template>
