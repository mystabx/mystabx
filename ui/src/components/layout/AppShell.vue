<script setup lang="ts">
import { computed, watchEffect } from "vue";
import { useRoute } from "vue-router";
import AuthModal from "../auth/AuthModal.vue";
import MembershipModal from "../membership/MembershipModal.vue";
import MessagesPopover from "../user/MessagesPopover.vue";
import UserMenu from "../user/UserMenu.vue";
import { bindShellTabRole } from "../../api/shellTabs";
import { useAuth } from "../../composables/useAuth";
import { useMembership } from "../../composables/useMembership";
import { useNoDragChrome } from "../../composables/useNoDragChrome";
import { useTheme } from "../../composables/useTheme";
import { useUserMenu } from "../../composables/useUserMenu";
import SideBar from "./SideBar.vue";
import SiteFooter from "./SiteFooter.vue";
import TopBar from "./TopBar.vue";

const { initTheme } = useTheme();
initTheme();
useNoDragChrome(".app-shell");

const route = useRoute();
const isBackend = computed(
  () => route.meta.shell === "backend" || String(route.path).startsWith("/backend"),
);

watchEffect(() => {
  bindShellTabRole(isBackend.value ? "backend" : "portal");
});

const { upgradeOpen } = useMembership();
const { authOpen } = useAuth();
const { menuOpen } = useUserMenu();
</script>

<template>
  <div class="app-shell" :class="{ 'is-backend': isBackend }">
    <SideBar />
    <div class="main">
      <TopBar v-if="!isBackend" />
      <RouterView v-slot="{ Component, route: r }">
        <Transition name="route-fade" mode="out-in">
          <component :is="Component" :key="r.path" />
        </Transition>
      </RouterView>
      <SiteFooter v-if="!isBackend" />
    </div>
    <MembershipModal v-model:open="upgradeOpen" />
    <AuthModal v-model:open="authOpen" />
    <UserMenu v-model:open="menuOpen" />
    <MessagesPopover />
  </div>
</template>
