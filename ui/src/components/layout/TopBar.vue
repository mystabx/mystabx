<script setup lang="ts">
import { computed } from "vue";
import { useRouter } from "vue-router";
import { userAvatarLabel } from "../../api/userDisplay";
import { useAuth } from "../../composables/useAuth";
import { useChromeGlass } from "../../composables/useChromeGlass";
import { useTheme } from "../../composables/useTheme";
import { useUserMenu } from "../../composables/useUserMenu";

const router = useRouter();
const { chromeGlass } = useChromeGlass();
const { theme, toggleTheme } = useTheme();
const { isGuest, isSignedIn, user, openAuth } = useAuth();
const { toggleUserMenu } = useUserMenu();

const avatarLabel = computed(() => userAvatarLabel(user.value?.displayName));
const avatarWide = computed(() => avatarLabel.value.length > 1);

function onDemoPlatform() {
  if (isGuest.value) {
    openAuth("login");
    return;
  }
  void router.push({ name: "backend-home" });
}
</script>

<template>
  <header class="head no-drag-chrome" :class="{ 'is-glass': chromeGlass }">
    <button class="search-btn" type="button" aria-label="Search" draggable="false">
      <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
        <circle cx="11" cy="11" r="7" />
        <path d="m20 20-3.5-3.5" stroke-linecap="round" />
      </svg>
      <span class="lbl"><span class="lbl-long">Search guides, brokers, APIs…</span></span>
      <kbd>⌘K</kbd>
    </button>

    <div class="head-end">
      <button
        class="theme-btn"
        type="button"
        draggable="false"
        :aria-label="theme === 'dark' ? '切换到浅色主题' : '切换到深色主题'"
        @click="toggleTheme"
      >
        <svg
          v-if="theme === 'dark'"
          class="theme-icon"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="1.8"
          stroke-linecap="round"
          aria-hidden="true"
        >
          <circle cx="12" cy="12" r="3.6" />
          <path d="M12 2.75v2.1M12 19.15v2.1M4.55 4.55l1.5 1.5M17.95 17.95l1.5 1.5M2.75 12h2.1M19.15 12h2.1M4.55 19.45l1.5-1.5M17.95 6.05l1.5-1.5" />
        </svg>
        <svg
          v-else
          class="theme-icon"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="1.8"
          stroke-linecap="round"
          stroke-linejoin="round"
          aria-hidden="true"
        >
          <path d="M20.2 14.05A7.85 7.85 0 0 1 9.95 3.8 8.6 8.6 0 1 0 20.2 14.05Z" />
        </svg>
      </button>

      <button
        type="button"
        class="demo-pill"
        draggable="false"
        :title="isGuest ? '登录后进入量化平台演示' : '进入量化平台演示后台'"
        @click="onDemoPlatform"
      >
        量化平台演示
      </button>

      <div v-if="isSignedIn" class="auth-user-chip">
        <button
          type="button"
          class="user-chip"
          draggable="false"
          :aria-label="`当前用户 ${user?.displayName}，打开用户菜单`"
          :title="user?.email || user?.provider || '已登录 · 点击打开用户菜单'"
          :aria-haspopup="true"
          @click="toggleUserMenu"
        >
          <span
            class="av user-av-fallback"
            :class="{ wide: avatarWide }"
            aria-hidden="true"
          >{{ avatarLabel }}</span>
          <span class="user-chip-name">{{ user?.displayName }}</span>
        </button>
      </div>

      <a
        class="btn btn-sm gh-pill"
        href="https://github.com/mystabx/mystabx"
        target="_blank"
        rel="noopener"
        draggable="false"
      >
        <svg class="gh-mark" viewBox="0 0 16 16" aria-hidden="true">
          <path
            fill="currentColor"
            d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27s1.36.09 2 .27c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8Z"
          />
        </svg>
        @mystabx
      </a>
    </div>
  </header>
</template>
