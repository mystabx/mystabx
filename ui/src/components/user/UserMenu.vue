<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import {
  checkInToday,
  ensureRegisteredStub,
  hasCheckedInToday,
} from "../../api/membership";
import { openOrFocusPortalTab } from "../../api/shellTabs";
import { userAvatarLabel } from "../../api/userDisplay";
import { useAuth } from "../../composables/useAuth";
import { useMembership } from "../../composables/useMembership";
import { useMessages } from "../../composables/useMessages";
import { useTheme, type ThemePreference } from "../../composables/useTheme";
import { useUserMenu } from "../../composables/useUserMenu";

const open = defineModel<boolean>("open", { default: false });

const route = useRoute();
const router = useRouter();
const { user, signOut } = useAuth();
const {
  pointsBalance,
  openUpgrade,
  refreshPoints,
  currentTierId,
  currentTierName,
  refreshTier,
} = useMembership();
const { themePreference, setThemePreference } = useTheme();
const { anchor, preferUp, closeUserMenu } = useUserMenu();
const { hasUnread, openInbox } = useMessages();

const isBackend = computed(
  () => route.meta.shell === "backend" || String(route.path).startsWith("/backend"),
);

const checkinFlash = ref("");
const checkedIn = ref(false);
const stubNote = ref("");
const themeOpen = ref(false);

const themeOptions: { id: ThemePreference; label: string }[] = [
  { id: "dark", label: "暗色" },
  { id: "light", label: "亮色" },
  { id: "system", label: "跟随系统" },
];

const avatarLabel = computed(() => userAvatarLabel(user.value?.displayName));
const avatarWide = computed(() => avatarLabel.value.length > 1);
const showUpgradeCta = computed(() => currentTierId.value !== "ultra");
const checkinLabel = computed(() => (checkedIn.value ? "已签到" : "签到"));

const themeTrailing = computed(() => {
  const hit = themeOptions.find((o) => o.id === themePreference.value);
  return hit?.label || "跟随系统";
});

const panelStyle = computed(() => {
  const a = anchor.value;
  if (!a) {
    return { top: "72px", right: "16px" } as Record<string, string>;
  }
  const width = 312;
  const gap = 8;
  const left = Math.min(
    Math.max(12, a.right - width),
    window.innerWidth - width - 12,
  );
  if (preferUp.value) {
    return {
      left: `${left}px`,
      bottom: `${Math.max(12, window.innerHeight - a.top + gap)}px`,
      top: "auto",
    };
  }
  return {
    left: `${left}px`,
    top: `${a.bottom + gap}px`,
    bottom: "auto",
  };
});

function refreshCheckin() {
  checkedIn.value = hasCheckedInToday();
}

function dismiss() {
  closeUserMenu();
  open.value = false;
  stubNote.value = "";
  themeOpen.value = false;
}

function onUpgrade() {
  dismiss();
  openUpgrade();
}

function onCheckIn() {
  ensureRegisteredStub();
  const next = checkInToday(10);
  if (next == null) {
    checkinFlash.value = "今日已签到";
    refreshCheckin();
    refreshPoints();
    return;
  }
  checkinFlash.value = "+10 积分";
  refreshCheckin();
  refreshPoints();
}

function onInvite() {
  stubNote.value = "邀请好友即将推出（stub）";
}

function onMessages() {
  dismiss();
  openInbox();
}

function onStub(label: string) {
  stubNote.value = `${label} · 即将接入（stub）`;
}

function onSettings() {
  if (isBackend.value) {
    dismiss();
    void router.push({ name: "backend-settings-environments" });
    return;
  }
  stubNote.value = "设置 · 即将接入（stub）";
}

function toggleThemeSubmenu() {
  themeOpen.value = !themeOpen.value;
  stubNote.value = "";
}

function onPickTheme(pref: ThemePreference) {
  setThemePreference(pref);
  stubNote.value =
    pref === "system"
      ? "已跟随系统外观（prefers-color-scheme）"
      : pref === "dark"
        ? "已切换到暗色"
        : "已切换到亮色";
}

function onReturnPortal() {
  dismiss();
  // Same as former backend TopBar「返回门户」: focus portal tab or open #/home.
  void openOrFocusPortalTab();
}

function onSignOut() {
  dismiss();
  signOut();
}

function onDocPointer(e: PointerEvent) {
  if (!open.value) return;
  const t = e.target as HTMLElement | null;
  if (!t) return;
  if (t.closest(".user-menu") || t.closest(".user-pill") || t.closest(".user-chip")) return;
  dismiss();
}

function onKey(e: KeyboardEvent) {
  if (e.key === "Escape" && open.value) dismiss();
}

watch(open, (v) => {
  if (v) {
    refreshTier();
    refreshPoints();
    refreshCheckin();
    checkinFlash.value = "";
    stubNote.value = "";
    themeOpen.value = false;
  }
});

onMounted(() => {
  window.addEventListener("pointerdown", onDocPointer, true);
  window.addEventListener("keydown", onKey);
});

onUnmounted(() => {
  window.removeEventListener("pointerdown", onDocPointer, true);
  window.removeEventListener("keydown", onKey);
});
</script>

<template>
  <Teleport to="body">
    <Transition name="popover-fade">
      <div
        v-if="open"
        class="user-menu"
        role="menu"
        aria-label="用户菜单"
        :style="panelStyle"
      >
      <header class="um-head">
        <div class="um-head-top">
          <div class="um-avatar-wrap" aria-hidden="true">
            <img
              v-if="user?.avatarUrl"
              class="um-av"
              :src="user.avatarUrl"
              width="44"
              height="44"
              alt=""
            />
            <span v-else class="um-av um-av-fallback" :class="{ wide: avatarWide }">{{
              avatarLabel
            }}</span>
          </div>
          <div class="um-meta">
            <div class="um-name-row">
              <span class="user-name-stack">
                <span class="um-name">{{ user?.displayName || "用户" }}</span>
                <span class="user-tier-badge is-super" :data-tier="currentTierId">{{
                  currentTierName
                }}</span>
              </span>
            </div>
            <div class="um-sub">
              <span class="um-pts">积分 {{ pointsBalance }}</span>
              <span v-if="checkinFlash" class="um-flash">{{ checkinFlash }}</span>
            </div>
          </div>
          <div class="um-head-actions">
            <button
              type="button"
              class="um-checkin-text"
              :class="{ 'is-done': checkedIn }"
              role="menuitem"
              :disabled="checkedIn"
              :title="checkedIn ? '今日已签到' : '每日签到 +10 积分'"
              @click="onCheckIn"
            >
              {{ checkinLabel }}
            </button>
            <button type="button" class="um-close" aria-label="关闭用户菜单" @click="dismiss">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                <path d="M6 6l12 12M18 6 6 18" stroke-linecap="round" />
              </svg>
            </button>
          </div>
        </div>
        <div v-if="user?.email" class="um-email" :title="user.email">{{ user.email }}</div>
      </header>

      <div class="um-cta-block">
        <button
          v-if="showUpgradeCta"
          type="button"
          class="um-cta-upgrade"
          role="menuitem"
          @click="onUpgrade"
        >
          <span class="um-cta-label">升级权益</span>
          <span class="um-cta-hint">Lite / Pro / Ultra</span>
        </button>
        <button type="button" class="um-cta-invite" role="menuitem" @click="onInvite">
          <span>邀请好友</span>
          <span class="um-soon">即将推出</span>
        </button>
      </div>

      <ul class="um-list" role="none">
        <li v-if="isBackend">
          <button
            type="button"
            role="menuitem"
            title="切换到已打开的知识平台门户标签（无则新开）"
            @click="onReturnPortal"
          >
            返回门户
          </button>
        </li>
        <li>
          <button type="button" role="menuitem" @click="onStub('我的账户')">我的账户</button>
        </li>
        <li>
          <button type="button" role="menuitem" class="um-msg-row" @click="onMessages">
            消息
            <span v-if="hasUnread" class="msg-unread-dot um-msg-dot" aria-label="有未读消息" />
          </button>
        </li>
        <li>
          <button type="button" role="menuitem" @click="onStub('语言')">
            语言
            <span class="um-trailing">简体中文</span>
          </button>
        </li>
        <li class="um-theme-item">
          <button
            type="button"
            role="menuitem"
            :aria-expanded="themeOpen"
            @click="toggleThemeSubmenu"
          >
            主题
            <span class="um-trailing">
              {{ themeTrailing }}
              <span class="um-chev" :class="{ open: themeOpen }" aria-hidden="true">›</span>
            </span>
          </button>
          <ul v-if="themeOpen" class="um-submenu" role="menu" aria-label="主题">
            <li v-for="opt in themeOptions" :key="opt.id">
              <button
                type="button"
                role="menuitemradio"
                :aria-checked="themePreference === opt.id"
                :class="{ on: themePreference === opt.id }"
                @click="onPickTheme(opt.id)"
              >
                <span>{{ opt.label }}</span>
                <span v-if="themePreference === opt.id" class="um-check" aria-hidden="true">✓</span>
              </button>
            </li>
          </ul>
        </li>
        <li>
          <button type="button" role="menuitem" @click="onSettings">设置</button>
        </li>
      </ul>

      <p v-if="stubNote" class="um-note" role="status">{{ stubNote }}</p>

      <div class="um-foot">
        <button type="button" class="um-logout" role="menuitem" @click="onSignOut">
          退出登录
        </button>
      </div>
      </div>
    </Transition>
  </Teleport>
</template>
