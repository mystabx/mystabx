<script setup lang="ts">
import { computed, watch } from "vue";
import { RouterLink, useRoute } from "vue-router";
import { userAvatarLabel } from "../../api/userDisplay";
import PaidContentCard from "../home/PaidContentCard.vue";
import NavItem from "../nav/NavItem.vue";
import {
  backendHomeNav,
  backendNavGroups,
  browseNav,
  homeNav,
  learnNav,
} from "../nav/navConfig";
import { useAuth } from "../../composables/useAuth";
import { useChromeGlass } from "../../composables/useChromeGlass";
import { useDocsCounts } from "../../composables/useDocsCounts";
import { useMembership } from "../../composables/useMembership";
import { useTheme } from "../../composables/useTheme";
import { useUserMenu } from "../../composables/useUserMenu";

const route = useRoute();
const { chromeGlass } = useChromeGlass();
const { theme } = useTheme();
const { openUpgrade, pointsBalance, currentTierId, currentTierName, refreshTier } =
  useMembership();
const { isGuest, isSignedIn, user, openAuth } = useAuth();
const { toggleUserMenu, menuOpen } = useUserMenu();
useDocsCounts();

const isBackend = computed(
  () => route.meta.shell === "backend" || String(route.path).startsWith("/backend"),
);

const sidePaidStat = computed(() => `积分 ${pointsBalance.value}`);
const sidePaidDesc = "升级解锁搭建手册完整章节与模板。";

const wordmark = computed(() =>
  theme.value === "dark" ? "/brand-wordmark-light.png" : "/brand-wordmark-dark.png",
);

const avatarLabel = computed(() => userAvatarLabel(user.value?.displayName));
const avatarWide = computed(() => avatarLabel.value.length > 1);

watch(menuOpen, (v) => {
  if (v) refreshTier();
});

const brandAria = computed(() =>
  isBackend.value ? "mystabx 量化平台演示" : "mystabx 知识平台",
);
const brandTo = computed(() =>
  isBackend.value ? { name: "backend-home" } : { name: "home" },
);
</script>

<template>
  <aside class="side no-drag-chrome" :aria-label="isBackend ? '后台侧栏导航' : '门户侧栏导航'">
    <div class="side-top" :class="{ 'is-glass': chromeGlass }">
      <RouterLink
        class="brand"
        :to="brandTo"
        :aria-label="brandAria"
        draggable="false"
      >
        <img class="brand-wordmark" :src="wordmark" alt="mystabx" height="28" draggable="false" />
      </RouterLink>
    </div>

    <nav class="side-nav" @dragstart.capture.prevent>
      <template v-if="isBackend">
        <NavItem :item="backendHomeNav" :show-count="false" />
        <div v-for="group in backendNavGroups" :key="group.heading" class="side-section">
          <div class="side-h">{{ group.heading }}</div>
          <NavItem
            v-for="item in group.items"
            :key="item.slug"
            :item="item"
            :show-count="false"
          />
        </div>
      </template>
      <template v-else>
        <NavItem :item="homeNav" :show-count="false" />

        <div class="side-section">
          <div class="side-h">浏览 Browse</div>
          <NavItem v-for="item in browseNav" :key="item.slug" :item="item" />
        </div>

        <div class="side-section">
          <div class="side-h">学习 Learn</div>
          <NavItem v-for="item in learnNav" :key="item.slug" :item="item" />
        </div>
      </template>
    </nav>

    <div class="side-foot">
      <template v-if="isGuest">
        <PaidContentCard
          v-if="!isBackend"
          variant="compact"
          eyebrow="Upgrade & guide"
          title="Mystabx"
          title-em="权益"
          :stat="sidePaidStat"
          :description="sidePaidDesc"
          primary-label="升级"
          secondary-label="手册 →"
          @primary="openUpgrade"
        />

        <div class="side-auth">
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
      </template>
      <div v-else-if="isSignedIn" class="side-user-row">
        <button
          type="button"
          class="user-pill"
          draggable="false"
          :aria-label="`当前用户 ${user?.displayName}，打开用户菜单`"
          :title="user?.email || user?.provider || '已登录 · 点击打开用户菜单'"
          :aria-haspopup="true"
          @click="toggleUserMenu"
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
          <span
            v-else
            class="av user-av-fallback"
            :class="{ wide: avatarWide }"
            aria-hidden="true"
          >{{ avatarLabel }}</span>
          <span class="user-name-stack">
            <span class="user-name">{{ user?.displayName }}</span>
            <span class="user-tier-badge is-super" :data-tier="currentTierId">{{
              currentTierName
            }}</span>
          </span>
        </button>
      </div>
    </div>
  </aside>
</template>
