<script setup lang="ts">
import { computed } from "vue";
import {
  formatPct,
  formatPrice,
  formatSigned,
  formatVol,
} from "../../lib/format";

const props = withDefaults(
  defineProps<{
    value: number | null | undefined;
    format?: "price" | "qty" | "percent" | "signed";
    precision?: number;
    /** Color by sign when true. */
    signedColor?: boolean;
  }>(),
  {
    format: "price",
    precision: undefined,
    signedColor: false,
  },
);

const text = computed(() => {
  switch (props.format) {
    case "qty":
      return formatVol(props.value);
    case "percent":
      return formatPct(props.value);
    case "signed":
      return formatSigned(props.value, props.precision ?? 1);
    default:
      return formatPrice(props.value, props.precision);
  }
});

const dir = computed(() => {
  if (!props.signedColor || props.value == null) return "";
  const n = Number(props.value);
  if (n > 0) return "chg-up";
  if (n < 0) return "chg-down";
  return "";
});
</script>

<template>
  <span class="mx-number" :class="dir">{{ text }}</span>
</template>

<style scoped>
.mx-number {
  font-family: var(--font-code);
  font-variant-numeric: tabular-nums;
  font-weight: 650;
  color: var(--mx-text, var(--ink));
}

.mx-number.chg-up {
  color: var(--mx-up);
}

.mx-number.chg-down {
  color: var(--mx-down);
}
</style>
