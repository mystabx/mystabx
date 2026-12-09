<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, watch } from "vue";
import { getLocalDevAuthPrefill } from "../../api/localDevAuth";
import { useAuth, type AuthMode } from "../../composables/useAuth";
import { useBackdropDismiss } from "../../composables/useBackdropDismiss";
import { useTheme } from "../../composables/useTheme";

const open = defineModel<boolean>("open", { default: false });

const { theme } = useTheme();
const wordmark = computed(() =>
  theme.value === "dark" ? "/brand-wordmark-light.png" : "/brand-wordmark-dark.png",
);

const {
  authMode,
  authFlash,
  closeAuth,
  signInLocal,
  signInProvider,
  requestCode,
  registerWithCode,
  resetPasswordWithCode,
} = useAuth();

function dismissAuth() {
  closeAuth();
  open.value = false;
}

const {
  onPointerDown: onBackdropPointerDown,
  onPointerUp: onBackdropPointerUp,
  onPointerCancel: onBackdropPointerCancel,
} = useBackdropDismiss(dismissAuth);

const email = ref("");
const password = ref("");
const code = ref("");
const localNote = ref("");
const sending = ref(false);
const cooldown = ref(0);
let cooldownTimer: ReturnType<typeof setInterval> | null = null;

const title = computed(() => {
  if (authMode.value === "register") return "注册";
  if (authMode.value === "forgot") return "重置密码";
  return "登录";
});

const submitLabel = computed(() => {
  if (authMode.value === "register") return "注册并进入";
  if (authMode.value === "forgot") return "重置并登录";
  return "登录";
});

const needsCode = computed(() => authMode.value === "register" || authMode.value === "forgot");
const codePurpose = computed(() => (authMode.value === "forgot" ? "reset" : "register"));

function clearCooldown() {
  if (cooldownTimer) {
    clearInterval(cooldownTimer);
    cooldownTimer = null;
  }
  cooldown.value = 0;
}

function startCooldown(sec = 60) {
  clearCooldown();
  cooldown.value = sec;
  cooldownTimer = setInterval(() => {
    cooldown.value -= 1;
    if (cooldown.value <= 0) clearCooldown();
  }, 1000);
}

function resetFields() {
  email.value = "";
  password.value = "";
  code.value = "";
  localNote.value = "";
  clearCooldown();
}

/** Prefill login fields from `.env.development.local` only when `import.meta.env.DEV`. */
function applyLocalDevPrefill() {
  if (authMode.value !== "login") return;
  const prefill = getLocalDevAuthPrefill();
  if (!prefill) return;
  email.value = prefill.email;
  password.value = prefill.password;
}

watch(open, (v) => {
  if (!v) return;
  resetFields();
  applyLocalDevPrefill();
});

watch(authMode, () => {
  localNote.value = "";
  code.value = "";
  clearCooldown();
});

function setMode(mode: AuthMode) {
  authMode.value = mode;
}

async function onSendCode() {
  if (cooldown.value > 0 || sending.value) return;
  sending.value = true;
  localNote.value = "";
  try {
    const res = await requestCode(email.value, codePurpose.value);
    if (!res.ok) {
      localNote.value = res.message;
      return;
    }
    startCooldown(60);
    localNote.value = res.codeForDev
      ? `${res.message} · 开发码 ${res.codeForDev}`
      : res.message;
  } finally {
    sending.value = false;
  }
}

async function onSubmit(e: Event) {
  e.preventDefault();
  localNote.value = "";
  if (authMode.value === "login") {
    const ok = signInLocal(email.value, password.value);
    if (!ok) localNote.value = authFlash.value || "请检查输入";
    return;
  }
  if (authMode.value === "register") {
    const ok = await registerWithCode(email.value, code.value, password.value);
    if (!ok) localNote.value = authFlash.value || "注册失败";
    return;
  }
  if (authMode.value === "forgot") {
    const ok = await resetPasswordWithCode(email.value, code.value, password.value);
    if (!ok) localNote.value = authFlash.value || "重置失败";
  }
}

function onKey(e: KeyboardEvent) {
  if (e.key === "Escape" && open.value) dismissAuth();
}

onMounted(() => window.addEventListener("keydown", onKey));
onUnmounted(() => {
  window.removeEventListener("keydown", onKey);
  clearCooldown();
});
</script>

<template>
  <Teleport to="body">
    <Transition name="modal-fade">
      <div
        v-if="open"
        class="auth-overlay"
        role="presentation"
        @pointerdown="onBackdropPointerDown"
        @pointerup="onBackdropPointerUp"
        @pointercancel="onBackdropPointerCancel"
      >
        <div class="auth-dialog" role="dialog" aria-modal="true" aria-labelledby="auth-title">
        <header class="auth-head">
          <div class="auth-brand">
            <img class="auth-wordmark" :src="wordmark" alt="mystabx" height="28" draggable="false" />
            <div class="auth-titles">
              <p class="auth-kicker">Account</p>
              <h2 id="auth-title">{{ title }}</h2>
            </div>
          </div>
          <button type="button" class="auth-close" aria-label="关闭" @click="dismissAuth">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
              <path d="M6 6l12 12M18 6 6 18" stroke-linecap="round" />
            </svg>
          </button>
        </header>

        <div v-if="authMode !== 'forgot'" class="auth-tabs" role="tablist" aria-label="登录或注册">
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
        <button
          v-else
          type="button"
          class="auth-back"
          @click="setMode('login')"
        >
          ← 返回登录
        </button>

        <form class="auth-form" @submit="onSubmit">
          <label>
            邮箱
            <input
              v-model="email"
              type="email"
              autocomplete="username"
              placeholder="you@example.com"
              required
            />
          </label>

          <div v-if="needsCode" class="auth-code-row">
            <label class="auth-code-field">
              验证码
              <input
                v-model="code"
                type="text"
                inputmode="numeric"
                autocomplete="one-time-code"
                placeholder="6 位验证码"
                maxlength="8"
                required
              />
            </label>
            <button
              type="button"
              class="auth-send-code"
              :disabled="sending || cooldown > 0 || !email.includes('@')"
              @click="onSendCode"
            >
              {{ cooldown > 0 ? `${cooldown}s` : sending ? "发送中…" : "获取验证码" }}
            </button>
          </div>

          <label>
            {{ authMode === "forgot" ? "新密码" : "密码" }}
            <input
              v-model="password"
              type="password"
              :autocomplete="authMode === 'login' ? 'current-password' : 'new-password'"
              :placeholder="authMode === 'login' ? '任意（stub）' : '至少 6 位'"
              required
            />
          </label>

          <p v-if="authMode === 'login'" class="auth-forgot-wrap">
            <button type="button" class="auth-forgot" @click="setMode('forgot')">忘记密码？</button>
          </p>

          <button type="submit" class="auth-submit">{{ submitLabel }}</button>
        </form>

        <p v-if="localNote || authFlash" class="auth-note" role="status">{{ localNote || authFlash }}</p>

        <template v-if="authMode !== 'forgot'">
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
                <svg
                  class="auth-oauth-mark"
                  xmlns="http://www.w3.org/2000/svg"
                  viewBox="0 0 24 24"
                  width="20"
                  height="20"
                  preserveAspectRatio="xMidYMid meet"
                >
                  <path
                    fill="#07C160"
                    d="M8.691 2.188C3.891 2.188 0 5.476 0 9.53c0 2.212 1.17 4.203 3.002 5.55a.59.59 0 0 1 .213.665l-.39 1.48c-.019.07-.048.141-.048.213 0 .163.13.295.29.295a.326.326 0 0 0 .137-.03l1.844-.849a.908.908 0 0 1 .717-.054 10.5 10.5 0 0 0 2.926.418c.448 0 .886-.032 1.313-.094-.2-.657-.312-1.345-.312-2.057 0-3.746 3.586-6.785 8.006-6.785.19 0 .378.007.565.02C16.76 4.01 13.054 2.188 8.691 2.188zm-2.32 4.406c.545 0 .987.443.987.989s-.442.988-.987.988a.99.99 0 0 1-.988-.988c0-.546.443-.989.988-.989zm4.641 0c.545 0 .987.443.987.989s-.442.988-.987.988a.99.99 0 0 1-.988-.988c0-.546.443-.989.988-.989zm6.804 2.286c-3.618 0-6.553 2.512-6.553 5.61 0 1.78.98 3.376 2.512 4.445a.48.48 0 0 1 .174.54l-.247.934c-.015.056-.039.113-.039.171 0 .131.105.237.234.237a.26.26 0 0 0 .11-.024l1.48-.682a.73.73 0 0 1 .576-.043 8.48 8.48 0 0 0 2.753.45c3.618 0 6.553-2.513 6.553-5.611 0-3.098-2.935-5.61-6.553-5.61zM14.5 12.5a.75.75 0 1 1 0-1.5.75.75 0 0 1 0 1.5zm3.5 0a.75.75 0 1 1 0-1.5.75.75 0 0 1 0 1.5z"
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
                <svg
                  class="auth-oauth-mark"
                  xmlns="http://www.w3.org/2000/svg"
                  viewBox="0 0 48 48"
                  width="20"
                  height="20"
                  fill="none"
                  preserveAspectRatio="xMidYMid meet"
                >
                  <path
                    d="M10 8c0 1 7 3.5 14.745 16.744 0 0 4.184-4.363 6.255-5.744 1.5-1 2.712-1.332 2.712-1.332C33.712 15.156 29.5 8 28 8z"
                    fill="#00D6B9"
                  />
                  <path
                    d="M43.5 18.5c-1-.667-3.65-1.771-6.5-1.5a15 15 0 0 0-3.288.668S32.5 18 31 19c-2.07 1.38-6.255 5.744-6.255 5.744-1.428 1.397-3.05 2.732-5.245 3.756 0 0 7 3 11.5 3 5.063 0 7-3.5 7-3.5 1.5-3.305 3.5-7 5.5-9.5"
                    fill="#163C9A"
                  />
                  <path
                    d="M4 17.5v17c0 1 6 5.5 15 5.5 10 0 17.05-7.705 19-12 0 0-1.937 3.5-7 3.5-4.5 0-11.5-3-11.5-3-5.117-2.239-10.03-6.577-12.906-9.117C4.974 17.953 4 17.093 4 17.5"
                    fill="#3370FF"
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
                <svg class="auth-oauth-mark" viewBox="0 0 16 16" width="20" height="20" aria-hidden="true">
                  <path
                    fill="currentColor"
                    d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27s1.36.09 2 .27c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8Z"
                  />
                </svg>
              </span>
              <span class="auth-provider-label">GitHub</span>
            </button>
          </div>
        </template>

        <p class="auth-hint">
          邮箱验证码与第三方登录目前为本地演示，正式发信与 OAuth 将后续接入。
          <span class="auth-hint-ref">对接入口见 authMail 模块。</span>
        </p>
        </div>
      </div>
    </Transition>
  </Teleport>
</template>
