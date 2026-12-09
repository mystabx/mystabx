<script setup lang="ts">
withDefaults(
  defineProps<{
    label: string;
    tone?: "neutral" | "ok" | "warn" | "danger" | "accent";
    title?: string;
  }>(),
  { tone: "neutral" },
);
</script>

<template>
  <span
    class="mx-status-chip"
    :class="`tone-${tone}`"
    :title="title || label"
    role="status"
  >
    {{ label }}
  </span>
</template>

<style scoped>
.mx-status-chip {
  display: inline-flex;
  align-items: center;
  padding: 0 6px;
  height: 20px;
  border-radius: 3px;
  font-size: 11px;
  font-weight: 650;
  line-height: 1;
  border: 1px solid var(--mx-border, var(--rule));
  color: var(--mx-text, var(--ink-2));
  background: var(--mx-panel, var(--surface));
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
}

.tone-ok {
  color: var(--mx-down);
  border-color: color-mix(in srgb, var(--mx-down) 35%, var(--mx-border, var(--rule)));
  background: color-mix(in srgb, var(--mx-down) 12%, transparent);
}

.tone-warn {
  color: var(--mx-warn);
  border-color: color-mix(in srgb, var(--mx-warn) 35%, var(--mx-border, var(--rule)));
  background: color-mix(in srgb, var(--mx-warn) 12%, transparent);
}

.tone-danger {
  color: var(--mx-danger);
  border-color: color-mix(in srgb, var(--mx-danger) 35%, var(--mx-border, var(--rule)));
  background: color-mix(in srgb, var(--mx-danger) 12%, transparent);
}

.tone-accent {
  color: var(--mx-accent);
  border-color: color-mix(in srgb, var(--mx-accent) 35%, var(--mx-border, var(--rule)));
  background: color-mix(in srgb, var(--mx-accent) 12%, transparent);
}
</style>
