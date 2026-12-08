<script setup lang="ts">
import { computed } from "vue";
import { RouterLink } from "vue-router";
import { userAvatarLabel } from "../../api/userDisplay";
import PaidContentCard from "../home/PaidContentCard.vue";
import NavItem from "../nav/NavItem.vue";
import { browseNav, homeNav, learnNav } from "../nav/navConfig";
import { useAuth } from "../../composables/useAuth";
import { useChromeGlass } from "../../composables/useChromeGlass";
import { useMembership } from "../../composables/useMembership";
import { useTheme } from "../../composables/useTheme";
import { useUserMenu } from "../../composables/useUserMenu";

const { chromeGlass } = useChromeGlass();
const { theme } = useTheme();
const { openUpgrade, pointsBalance } = useMembership();
const { isGuest, isSignedIn, user, openAuth } = useAuth();
const { toggleUserMenu } = useUserMenu();

const sidePaidDesc = computed(
  () => `积分 ${pointsBalance.value}。升级解锁搭建手册完整章节与模板。`,
);

const wordmark = computed(() =>
  theme.value === "dark" ? "/brand-wordmark-light.png" : "/brand-wordmark-dark.png",
);

const avatarLabel = computed(() => userAvatarLabel(user.value?.displayName));
const avatarWide = computed(() => avatarLabel.value.length > 1);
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
      <!-- Guest only: Upgrade promo + login/register. Hidden after sign-in. -->
      <template v-if="isGuest">
        <PaidContentCard
          variant="compact"
          eyebrow="Upgrade & guide"
          title="Mystabx"
          title-em="权益"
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
          <span class="user-name">{{ user?.displayName }}</span>
        </button>
      </div>
    </div>
  </aside>
</template>
