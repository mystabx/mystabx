<script setup lang="ts">
import { onMounted, onUnmounted, ref, watch } from "vue";
import { useAuth, type AuthMode } from "../../composables/useAuth";

const open = defineModel<boolean>("open", { default: false });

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
          <div>
            <p class="auth-kicker">Account</p>
            <h2 id="auth-title">{{ authMode === "register" ? "注册" : "登录" }}</h2>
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

        <div class="auth-providers" aria-label="第三方登录">
          <button type="button" class="auth-provider wechat" @click="signInProvider('wechat')">
            <span class="mark" aria-hidden="true">微</span>
            微信登录
          </button>
          <button type="button" class="auth-provider feishu" @click="signInProvider('feishu')">
            <span class="mark" aria-hidden="true">飞</span>
            飞书登录
          </button>
          <button type="button" class="auth-provider github" @click="signInProvider('github')">
            <span class="mark" aria-hidden="true">GH</span>
            GitHub
          </button>
        </div>

        <p class="auth-divider"><span>或使用邮箱（本地 stub）</span></p>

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
        <p class="auth-hint">第三方与邮箱均为前端 stub；OAuth 回调后续对接。</p>
      </div>
    </div>
  </Teleport>
</template>
