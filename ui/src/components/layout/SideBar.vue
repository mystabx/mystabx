<script setup lang="ts">
import { computed } from "vue";
import { RouterLink } from "vue-router";
import NavItem from "../nav/NavItem.vue";
import { browseNav, homeNav, learnNav } from "../nav/navConfig";
import { useAuth } from "../../composables/useAuth";
import { useChromeGlass } from "../../composables/useChromeGlass";
import { useMembership } from "../../composables/useMembership";
import { useTheme } from "../../composables/useTheme";

const { chromeGlass } = useChromeGlass();
const { theme } = useTheme();
const { openUpgrade, pointsBalance } = useMembership();
const { isGuest, isSignedIn, user, openAuth, signOut } = useAuth();

const wordmark = computed(() =>
  theme.value === "dark" ? "/brand-wordmark-light.png" : "/brand-wordmark-dark.png",
);

const userInitial = computed(() => {
  const n = (user.value?.displayName || "?").trim();
  return n ? n.charAt(0).toUpperCase() : "?";
});
</script>

<template>
  <aside class="side no-drag-chrome" aria-label="侧栏导航">
    <div class="side-top" :class="{ 'is-glass': chromeGlass }">
      <RouterLink
        class="brand"
        :to="{ name: 'home' }"
        aria-label="mystabx home"
        draggable="false"
      >
        <img class="brand-wordmark" :src="wordmark" alt="mystabx" height="28" draggable="false" />
      </RouterLink>
    </div>

    <nav class="side-nav" @dragstart.capture.prevent>
      <NavItem :item="homeNav" />

      <div class="side-section">
        <div class="side-h">浏览 Browse</div>
        <NavItem v-for="item in browseNav" :key="item.slug" :item="item" />
      </div>

      <div class="side-section">
        <div class="side-h">学习 Learn</div>
        <NavItem v-for="item in learnNav" :key="item.slug" :item="item" />
      </div>
    </nav>

    <div class="side-foot">
      <button
        type="button"
        class="side-promo"
        aria-label="打开升级权益方案"
        draggable="false"
        @click="openUpgrade"
      >
        <b>Upgrade &amp; guide</b>
        <span>升级会员解锁完整搭建指南与模板。积分 {{ pointsBalance }}，可兑折扣 / 券。</span>
        <em>
          Upgrade
          <svg class="icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
            <path d="M5 12h14M13 6l6 6-6 6" stroke-linecap="round" stroke-linejoin="round" />
          </svg>
        </em>
      </button>

      <div v-if="isGuest" class="side-auth">
        <p class="side-auth-copy">登录后可签到领积分、保存会员档位。</p>
        <div class="side-auth-actions">
          <button type="button" class="btn btn-sm auth-login" draggable="false" @click="openAuth('login')">
            登录
          </button>
          <button
            type="button"
            class="btn btn-sm btn-primary auth-register"
            draggable="false"
            @click="openAuth('register')"
          >
            注册
          </button>
        </div>
      </div>
      <div v-else-if="isSignedIn" class="side-user-row">
        <button
          type="button"
          class="user-pill"
          draggable="false"
          :aria-label="`当前用户 ${user?.displayName}`"
          :title="user?.email || user?.provider || '已登录'"
        >
          <img
            v-if="user?.avatarUrl"
            class="av"
            :src="user.avatarUrl"
            width="24"
            height="24"
            alt=""
            draggable="false"
          />
          <span v-else class="av user-av-fallback" aria-hidden="true">{{ userInitial }}</span>
          <span class="user-name">{{ user?.displayName }}</span>
        </button>
        <button type="button" class="btn btn-sm auth-logout" draggable="false" @click="signOut">退出</button>
      </div>
    </div>
  </aside>
</template>
