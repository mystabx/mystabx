<script setup lang="ts">
import { useAuth } from "../../composables/useAuth";
import { useChromeGlass } from "../../composables/useChromeGlass";
import { useEnvChip } from "../../composables/useEnvChip";
import { useTheme } from "../../composables/useTheme";

const { chromeGlass } = useChromeGlass();
const { theme, toggleTheme } = useTheme();
const { wsDetail, envLabel, envBadgeClass, envBadgeText, mdSourceLabel } = useEnvChip();
const { isGuest, isSignedIn, user, openAuth, signOut } = useAuth();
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
      <div
        class="quote-chip env-chip"
        :title="wsDetail + (mdSourceLabel ? ` · md ${mdSourceLabel}` : '')"
        aria-live="polite"
        aria-label="当前运行环境"
      >
        <span class="q-label">环境</span>
        <span class="q-last">{{ envLabel }}</span>
        <span class="q-badge" :class="envBadgeClass">{{ envBadgeText }}</span>
        <span v-if="mdSourceLabel" class="q-detail">md·{{ mdSourceLabel }}</span>
      </div>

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

      <div v-if="isGuest" class="auth-actions">
        <button type="button" class="btn btn-sm auth-login" draggable="false" @click="openAuth('login')">
          登录
        </button>
        <button type="button" class="btn btn-sm btn-primary auth-register" draggable="false" @click="openAuth('register')">
          注册
        </button>
      </div>
      <div v-else-if="isSignedIn" class="auth-user-chip">
        <button
          type="button"
          class="user-chip"
          draggable="false"
          :aria-label="`当前用户 ${user?.displayName}`"
          :title="user?.email || user?.provider || ''"
        >
          <span class="av user-av-fallback" aria-hidden="true">
            {{ (user?.displayName || "?").charAt(0).toUpperCase() }}
          </span>
          <span class="user-chip-name">{{ user?.displayName }}</span>
        </button>
        <button type="button" class="btn btn-sm auth-logout" draggable="false" @click="signOut">退出</button>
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
