<script setup lang="ts">
import { computed } from "vue";

const props = withDefaults(
  defineProps<{
    title?: string;
    loading?: boolean;
    error?: string | null;
    empty?: boolean;
    collapsible?: boolean;
    density?: "compact" | "comfortable";
    lazy?: boolean;
  }>(),
  {
    title: "",
    loading: false,
    error: null,
    empty: false,
    collapsible: false,
    density: "compact",
    lazy: false,
  },
);

const emit = defineEmits<{
  retry: [];
  toggle: [collapsed: boolean];
}>();

const collapsed = defineModel<boolean>("collapsed", { default: false });

const showBody = computed(() => !props.collapsible || !collapsed.value);
</script>

<template>
  <section
    class="mx-base-panel"
    :class="[`density-${density}`, { 'is-collapsed': collapsed }]"
    :style="lazy ? { contentVisibility: 'auto' } : undefined"
  >
    <header v-if="title || $slots.header || $slots.toolbar || collapsible" class="mx-base-panel__head">
      <div class="mx-base-panel__title-row">
        <button
          v-if="collapsible"
          type="button"
          class="mx-base-panel__toggle"
          :aria-expanded="!collapsed"
          :aria-label="collapsed ? '展开面板' : '折叠面板'"
          @click="
            collapsed = !collapsed;
            emit('toggle', collapsed);
          "
        >
          {{ collapsed ? "▸" : "▾" }}
        </button>
        <slot name="header">
          <h3 v-if="title" class="mx-base-panel__title">{{ title }}</h3>
        </slot>
      </div>
      <div v-if="$slots.toolbar" class="mx-base-panel__toolbar">
        <slot name="toolbar" />
      </div>
    </header>

    <div v-if="showBody" class="mx-base-panel__body">
      <div v-if="loading" class="mx-base-panel__skel" aria-hidden="true">
        <div class="skel-line" />
        <div class="skel-line short" />
      </div>
      <div v-else-if="error" class="mx-base-panel__error" role="alert">
        <span>{{ error }}</span>
        <button type="button" class="mx-base-panel__retry" aria-label="重试" @click="emit('retry')">
          重试
        </button>
      </div>
      <div v-else-if="empty" class="mx-base-panel__empty">
        <slot name="empty">暂无数据</slot>
      </div>
      <slot v-else />
    </div>

    <footer v-if="showBody && $slots.footer" class="mx-base-panel__footer">
      <slot name="footer" />
    </footer>
  </section>
</template>

<style scoped>
.mx-base-panel {
  display: flex;
  flex-direction: column;
  min-height: 0;
  border: 1px solid var(--mx-border, var(--rule));
  background: var(--mx-panel, var(--surface));
  color: var(--mx-text, var(--ink));
  contain: layout paint;
}

.mx-base-panel__head {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  padding: 6px 8px;
  border-bottom: 1px solid color-mix(in srgb, var(--mx-border, var(--rule)) 80%, transparent);
  flex-shrink: 0;
}

.mx-base-panel__title-row {
  display: flex;
  align-items: center;
  gap: 4px;
  min-width: 0;
}

.mx-base-panel__title {
  margin: 0;
  font-size: 12px;
  font-weight: 700;
  color: var(--mx-text, var(--ink-2));
}

.mx-base-panel__toggle {
  appearance: none;
  border: none;
  background: transparent;
  color: var(--mx-muted, var(--muted));
  cursor: pointer;
  padding: 0 2px;
  font-size: 11px;
}

.mx-base-panel__toggle:focus-visible {
  outline: 2px solid var(--mx-accent);
  outline-offset: 1px;
}

.mx-base-panel__toolbar {
  display: flex;
  gap: 4px;
  align-items: center;
}

.mx-base-panel__body {
  flex: 1;
  min-height: 0;
  padding: 6px 8px;
}

.density-comfortable .mx-base-panel__body {
  padding: 10px 12px;
}

.mx-base-panel__skel {
  display: grid;
  gap: 6px;
}

.skel-line {
  height: 10px;
  border-radius: 3px;
  background: color-mix(in srgb, var(--mx-muted, var(--muted)) 18%, transparent);
}

.skel-line.short {
  width: 55%;
}

.mx-base-panel__error,
.mx-base-panel__empty {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  min-height: 64px;
  font-size: 12px;
  color: var(--mx-muted, var(--muted));
}

.mx-base-panel__retry {
  appearance: none;
  border: 1px solid var(--mx-border, var(--rule));
  background: var(--mx-bg, var(--surface));
  color: var(--mx-text, var(--ink));
  border-radius: 4px;
  padding: 2px 8px;
  font-size: 11px;
  font-weight: 650;
  cursor: pointer;
}

.mx-base-panel__retry:focus-visible {
  outline: 2px solid var(--mx-accent);
  outline-offset: 1px;
}

.mx-base-panel__footer {
  padding: 4px 8px 6px;
  border-top: 1px solid color-mix(in srgb, var(--mx-border, var(--rule)) 70%, transparent);
  flex-shrink: 0;
}
</style>
