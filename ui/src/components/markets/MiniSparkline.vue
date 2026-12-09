<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
  points: number[];
  up?: boolean | null;
}>();

const path = computed(() => {
  const pts = props.points.filter((n) => Number.isFinite(n));
  if (pts.length < 2) return "";
  const w = 48;
  const h = 18;
  const min = Math.min(...pts);
  const max = Math.max(...pts);
  const span = max - min || 1;
  return pts
    .map((v, i) => {
      const x = (i / (pts.length - 1)) * w;
      const y = h - ((v - min) / span) * (h - 2) - 1;
      return `${i === 0 ? "M" : "L"}${x.toFixed(1)} ${y.toFixed(1)}`;
    })
    .join(" ");
});

const stroke = computed(() => {
  if (props.up === true) return "var(--mx-up)";
  if (props.up === false) return "var(--mx-down)";
  return "var(--mx-muted, var(--muted))";
});
</script>

<template>
  <svg
    class="spark"
    viewBox="0 0 48 18"
    width="48"
    height="18"
    aria-hidden="true"
  >
    <path
      v-if="path"
      :d="path"
      fill="none"
      :stroke="stroke"
      stroke-width="1.4"
      stroke-linecap="round"
      stroke-linejoin="round"
    />
    <line
      v-else
      x1="2"
      y1="9"
      x2="46"
      y2="9"
      stroke="var(--rule-strong)"
      stroke-width="1"
      stroke-dasharray="2 2"
    />
  </svg>
</template>

<style scoped>
.spark {
  display: block;
  flex-shrink: 0;
  opacity: 0.92;
}
</style>
