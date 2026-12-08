<script setup lang="ts">
import { computed } from "vue";

const props = defineProps<{
  points: number[];
  dir?: "" | "chg-up" | "chg-down" | "chg-flat";
}>();

const W = 48;
const H = 18;

const path = computed(() => {
  const pts = props.points.filter((n) => Number.isFinite(n));
  if (pts.length < 2) return "";
  const min = Math.min(...pts);
  const max = Math.max(...pts);
  const span = max - min || 1;
  return pts
    .map((p, i) => {
      const x = (i / (pts.length - 1)) * (W - 2) + 1;
      const y = H - 1 - ((p - min) / span) * (H - 2);
      return `${i === 0 ? "M" : "L"}${x.toFixed(1)} ${y.toFixed(1)}`;
    })
    .join(" ");
});
</script>

<template>
  <svg
    class="spark"
    :class="dir || 'chg-flat'"
    :viewBox="`0 0 ${W} ${H}`"
    width="48"
    height="18"
    aria-hidden="true"
  >
    <path v-if="path" :d="path" fill="none" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round" />
    <line
      v-else
      x1="4"
      y1="9"
      x2="44"
      y2="9"
      class="spark-empty"
      stroke-width="1"
    />
  </svg>
</template>

<style scoped>
.spark {
  display: block;
  flex-shrink: 0;
}

.spark path {
  stroke: var(--faint);
}

.spark.chg-up path {
  stroke: var(--down); /* 红涨 */
}

.spark.chg-down path {
  stroke: var(--up); /* 绿跌 */
}

.spark-empty {
  stroke: color-mix(in srgb, var(--rule) 80%, transparent);
}
</style>
