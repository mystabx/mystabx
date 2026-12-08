<script setup lang="ts">
import { computed } from "vue";
import { RouterLink } from "vue-router";
import SideNavIcon from "./SideNavIcon.vue";
import type { NavItemDef } from "./navConfig";
import { useDocsCounts } from "../../composables/useDocsCounts";

const props = withDefaults(
  defineProps<{ item: NavItemDef; showCount?: boolean }>(),
  { showCount: true },
);

const { countFor } = useDocsCounts();

const routeName = computed(() => props.item.routeName || props.item.slug);
const displayCount = computed(() => {
  if (!props.showCount) return undefined;
  // Badge items (e.g. Ebook / 规划中) keep the badge; counts are for Browse.
  if (props.item.badge) return undefined;
  return countFor(props.item.slug, props.item.count);
});
</script>

<template>
  <span
    v-if="item.later"
    class="side-a is-later"
    aria-disabled="true"
    draggable="false"
    :title="`${item.label}（规划中）`"
  >
    <SideNavIcon :name="item.icon" />
    <span class="side-label">{{ item.label }}</span>
    <span v-if="item.badge" class="side-new later">{{ item.badge }}</span>
  </span>
  <RouterLink
    v-else
    class="side-a"
    active-class="is-active"
    exact-active-class="is-active"
    draggable="false"
    :to="{ name: routeName }"
  >
    <SideNavIcon :name="item.icon" />
    <span class="side-label">{{ item.label }}</span>
    <span v-if="displayCount != null" class="side-n">{{ displayCount }}</span>
    <span v-else-if="item.badge" class="side-new">{{ item.badge }}</span>
  </RouterLink>
</template>
