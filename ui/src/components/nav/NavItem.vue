<script setup lang="ts">
import { computed } from "vue";
import { RouterLink, useRoute } from "vue-router";
import SideNavIcon from "./SideNavIcon.vue";
import type { NavItemDef } from "./navConfig";
import { useDocsCounts } from "../../composables/useDocsCounts";

const props = withDefaults(
  defineProps<{ item: NavItemDef; showCount?: boolean; sub?: boolean }>(),
  { showCount: true, sub: false },
);

const route = useRoute();
const { countFor } = useDocsCounts();

const routeName = computed(() => props.item.routeName || props.item.slug);
const displayCount = computed(() => {
  if (!props.showCount) return undefined;
  // Badge items (e.g. Ebook / 规划中) keep the badge; counts are for Browse.
  if (props.item.badge) return undefined;
  return countFor(props.item.slug, props.item.count);
});

const linkTo = computed(() => {
  const doc = props.item.defaultDoc;
  if (doc) {
    return {
      name: "docs-article",
      params: { slug: props.item.slug, name: doc },
    };
  }
  return { name: routeName.value };
});

/** Keep sidebar highlight on category catalog or any article under the slug. */
const sectionActive = computed(() => {
  const base = props.item.path;
  if (!base || !props.item.children?.length) return false;
  return route.path === base || route.path.startsWith(`${base}/`);
});

const slugSectionActive = computed(() => {
  if (!props.item.defaultDoc) return false;
  if (route.name === props.item.slug) return true;
  return (
    route.name === "docs-article" &&
    String(route.params.slug || "") === props.item.slug
  );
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
    v-slot="{ href, navigate, isActive }"
    custom
    :to="linkTo"
  >
    <a
      :href="href"
      class="side-a"
      :class="{
        'is-active': item.defaultDoc ? slugSectionActive : isActive || sectionActive,
        'is-sub': sub,
      }"
      draggable="false"
      @click="navigate"
    >
      <SideNavIcon :name="item.icon" />
      <span class="side-label">{{ item.label }}</span>
      <span v-if="displayCount != null" class="side-n">{{ displayCount }}</span>
      <span v-else-if="item.badge" class="side-new">{{ item.badge }}</span>
    </a>
  </RouterLink>
  <div v-if="item.children?.length" class="side-sub">
    <NavItem
      v-for="child in item.children"
      :key="child.slug"
      :item="child"
      :show-count="false"
      sub
    />
  </div>
</template>
