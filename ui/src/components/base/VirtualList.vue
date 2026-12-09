<script setup lang="ts" generic="T">
/**
 * Fixed-row-height virtual list (no @tanstack/vue-virtual yet — guide §12).
 * Budget: 2,000 rows @ 60fps with overscan 5–8.
 */
import { computed, onBeforeUnmount, onMounted, ref, watch } from "vue";

const props = withDefaults(
  defineProps<{
    items: T[];
    itemKey: (item: T, index: number) => string | number;
    /** Enable virtualization. */
    virtual?: boolean;
    rowHeight?: number;
    overscan?: number;
    /** Viewport height in px; 0 = fill parent. */
    height?: number;
  }>(),
  {
    virtual: true,
    rowHeight: 32,
    overscan: 6,
    height: 0,
  },
);

const emit = defineEmits<{
  visibleRangeChange: [range: { start: number; end: number }];
}>();

const scroller = ref<HTMLDivElement | null>(null);
const scrollTop = ref(0);
const viewportH = ref(240);

const totalH = computed(() => props.items.length * props.rowHeight);

const range = computed(() => {
  if (!props.virtual) {
    return { start: 0, end: props.items.length };
  }
  const start = Math.max(
    0,
    Math.floor(scrollTop.value / props.rowHeight) - props.overscan,
  );
  const visible = Math.ceil(viewportH.value / props.rowHeight) + props.overscan * 2;
  const end = Math.min(props.items.length, start + visible);
  return { start, end };
});

const slice = computed(() =>
  props.items.slice(range.value.start, range.value.end).map((item, i) => ({
    item,
    index: range.value.start + i,
  })),
);

const offsetY = computed(() => range.value.start * props.rowHeight);

function onScroll() {
  if (!scroller.value) return;
  scrollTop.value = scroller.value.scrollTop;
}

function measure() {
  if (!scroller.value) return;
  viewportH.value = scroller.value.clientHeight || props.height || 240;
}

let ro: ResizeObserver | null = null;

onMounted(() => {
  measure();
  if (scroller.value && typeof ResizeObserver !== "undefined") {
    ro = new ResizeObserver(() => measure());
    ro.observe(scroller.value);
  }
});

onBeforeUnmount(() => {
  ro?.disconnect();
  ro = null;
});

watch(
  range,
  (r) => emit("visibleRangeChange", { start: r.start, end: r.end }),
  { immediate: true },
);
</script>

<template>
  <div
    ref="scroller"
    class="mx-virtual-list"
    :style="height > 0 ? { height: `${height}px` } : undefined"
    @scroll.passive="onScroll"
  >
    <div class="mx-virtual-list__spacer" :style="{ height: `${totalH}px` }">
      <div
        class="mx-virtual-list__window"
        :style="{ transform: `translateY(${offsetY}px)` }"
      >
        <div
          v-for="{ item, index } in slice"
          :key="itemKey(item, index)"
          class="mx-virtual-list__row"
          :style="{ height: `${rowHeight}px` }"
        >
          <slot :item="item" :index="index" />
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.mx-virtual-list {
  overflow: auto;
  min-height: 0;
  flex: 1;
  contain: layout paint;
}

.mx-virtual-list__spacer {
  position: relative;
  width: 100%;
}

.mx-virtual-list__window {
  position: absolute;
  left: 0;
  right: 0;
  top: 0;
  will-change: transform;
}

.mx-virtual-list__row {
  display: flex;
  align-items: center;
  box-sizing: border-box;
}
</style>
