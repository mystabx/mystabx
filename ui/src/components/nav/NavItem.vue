<script setup lang="ts">
import { RouterLink } from "vue-router";
import SideNavIcon from "./SideNavIcon.vue";
import type { NavItemDef } from "./navConfig";

defineProps<{ item: NavItemDef }>();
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
    :to="{ name: item.slug }"
  >
    <SideNavIcon :name="item.icon" />
    <span class="side-label">{{ item.label }}</span>
    <span v-if="item.count != null" class="side-n">{{ item.count }}</span>
    <span v-else-if="item.badge" class="side-new">{{ item.badge }}</span>
  </RouterLink>
</template>
