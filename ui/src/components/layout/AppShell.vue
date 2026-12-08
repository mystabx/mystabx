<script setup lang="ts">
import AuthModal from "../auth/AuthModal.vue";
import MembershipModal from "../membership/MembershipModal.vue";
import UserMenu from "../user/UserMenu.vue";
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

const { upgradeOpen } = useMembership();
const { authOpen } = useAuth();
const { menuOpen } = useUserMenu();
</script>

<template>
  <div class="app-shell">
    <SideBar />
    <div class="main">
      <TopBar />
      <RouterView />
      <SiteFooter />
    </div>
    <MembershipModal v-model:open="upgradeOpen" />
    <AuthModal v-model:open="authOpen" />
    <UserMenu v-model:open="menuOpen" />
  </div>
</template>
