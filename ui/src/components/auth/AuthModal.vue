<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, watch } from "vue";
import { useAuth, type AuthMode } from "../../composables/useAuth";
import { useTheme } from "../../composables/useTheme";

const open = defineModel<boolean>("open", { default: false });

const { theme } = useTheme();
const wordmark = computed(() =>
  theme.value === "dark" ? "/brand-wordmark-light.png" : "/brand-wordmark-dark.png",
);

const { authMode, authFlash, closeAuth, signInLocal, signInProvider } = useAuth();

const email = ref("");
const password = ref("");
const localNote = ref("");

watch(open, (v) => {
  if (v) {
    email.value = "";
    password.value = "";
    localNote.value = "";
  }
});

watch(authMode, () => {
  localNote.value = "";
});

function setMode(mode: AuthMode) {
  authMode.value = mode;
}

function onSubmit(e: Event) {
  e.preventDefault();
  const ok = signInLocal(email.value, password.value, authMode.value);
  if (!ok) localNote.value = authFlash.value || "请检查输入";
}

function onKey(e: KeyboardEvent) {
  if (e.key === "Escape" && open.value) {
    closeAuth();
    open.value = false;
  }
}

onMounted(() => window.addEventListener("keydown", onKey));
onUnmounted(() => window.removeEventListener("keydown", onKey));
</script>

<template>
  <Teleport to="body">
    <div
      v-if="open"
      class="auth-overlay"
      role="presentation"
      @click.self="open = false"
    >
      <div class="auth-dialog" role="dialog" aria-modal="true" aria-labelledby="auth-title">
        <header class="auth-head">
          <div class="auth-brand">
            <img
              class="auth-wordmark"
              :src="wordmark"
              alt="mystabx"
              height="28"
              draggable="false"
            />
            <div class="auth-titles">
              <p class="auth-kicker">Account</p>
              <h2 id="auth-title">{{ authMode === "register" ? "注册" : "登录" }}</h2>
            </div>
          </div>
          <button type="button" class="auth-close" aria-label="关闭" @click="open = false">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
              <path d="M6 6l12 12M18 6 6 18" stroke-linecap="round" />
            </svg>
          </button>
        </header>

        <div class="auth-tabs" role="tablist" aria-label="登录或注册">
          <button
            type="button"
            role="tab"
            :aria-selected="authMode === 'login'"
            :class="{ on: authMode === 'login' }"
            @click="setMode('login')"
          >
            登录
          </button>
          <button
            type="button"
            role="tab"
            :aria-selected="authMode === 'register'"
            :class="{ on: authMode === 'register' }"
            @click="setMode('register')"
          >
            注册
          </button>
        </div>

        <form class="auth-form" @submit="onSubmit">
          <label>
            邮箱
            <input v-model="email" type="email" autocomplete="username" placeholder="you@example.com" required />
          </label>
          <label>
            密码
            <input
              v-model="password"
              type="password"
              autocomplete="current-password"
              placeholder="任意（stub 不校验）"
              required
            />
          </label>
          <button type="submit" class="auth-submit">
            {{ authMode === "register" ? "注册并进入" : "登录" }}
          </button>
        </form>

        <p v-if="localNote || authFlash" class="auth-note" role="status">{{ localNote || authFlash }}</p>

        <p class="auth-divider"><span>或使用第三方</span></p>

        <div class="auth-providers" aria-label="第三方登录">
          <button
            type="button"
            class="auth-provider wechat"
            title="微信登录（占位）"
            aria-label="微信登录"
            @click="signInProvider('wechat')"
          >
            <span class="auth-provider-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" width="20" height="20">
                <path
                  fill="#07C160"
                  d="M9.5 4.2c-3.7 0-6.7 2.5-6.7 5.6 0 1.8 1 3.3 2.6 4.4l-.6 2.2 2.5-1.3c.7.2 1.4.3 2.2.3.2 0 .5 0 .7-.1-.1-.4-.2-.9-.2-1.3 0-3.2 3.1-5.7 6.8-5.7.2 0 .5 0 .7.1C16.7 5.8 13.4 4.2 9.5 4.2Zm-2.3 3.1c.5 0 .9.4.9.9s-.4.9-.9.9-.9-.4-.9-.9.4-.9.9-.9Zm4.4 0c.5 0 .9.4.9.9s-.4.9-.9.9-.9-.4-.9-.9.4-.9.9-.9Z"
                />
                <path
                  fill="#07C160"
                  d="M20.3 11.6c0-2.6-2.6-4.7-5.8-4.7s-5.8 2.1-5.8 4.7 2.6 4.7 5.8 4.7c.6 0 1.2-.1 1.8-.2l2.1 1.1-.5-1.8c1.4-.9 2.4-2.2 2.4-3.8Zm-7.7-.7c-.4 0-.7-.3-.7-.7s.3-.7.7-.7.7.3.7.7-.3.7-.7.7Zm3.8 0c-.4 0-.7-.3-.7-.7s.3-.7.7-.7.7.3.7.7-.3.7-.7.7Z"
                />
              </svg>
            </span>
            <span class="auth-provider-label">微信</span>
          </button>
          <button
            type="button"
            class="auth-provider feishu"
            title="飞书登录（占位）"
            aria-label="飞书登录"
            @click="signInProvider('feishu')"
          >
            <span class="auth-provider-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24" width="20" height="20">
                <path
                  fill="#3370FF"
                  d="M6.2 3.5h7.1c.5 0 .9.2 1.2.6l3.1 4.3c.4.5.4 1.2 0 1.7l-3.1 4.3c-.3.4-.7.6-1.2.6H9.4l1.4 5.5c.1.4-.2.8-.6.9h-.2c-.3 0-.6-.2-.7-.5L5.4 9.2c-.2-.5 0-1.1.5-1.4L11 4.4H6.2c-.4 0-.7-.3-.7-.7s.3-.7.7-.7Z"
                />
                <path
                  fill="#00D6B9"
                  d="M14.8 8.2c0-.9.7-1.6 1.6-1.6h1.3c.9 0 1.6.7 1.6 1.6v1.3c0 .9-.7 1.6-1.6 1.6h-1.3c-.9 0-1.6-.7-1.6-1.6V8.2Z"
                />
              </svg>
            </span>
            <span class="auth-provider-label">飞书</span>
          </button>
          <button
            type="button"
            class="auth-provider github"
            title="GitHub 登录（占位）"
            aria-label="GitHub 登录"
            @click="signInProvider('github')"
          >
            <span class="auth-provider-icon" aria-hidden="true">
              <svg viewBox="0 0 16 16" width="20" height="20">
                <path
                  fill="currentColor"
                  d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27s1.36.09 2 .27c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8Z"
                />
              </svg>
            </span>
            <span class="auth-provider-label">GitHub</span>
          </button>
        </div>

        <p class="auth-hint">第三方与邮箱均为前端 stub；OAuth 回调后续对接。</p>
      </div>
    </div>
  </Teleport>
</template>
