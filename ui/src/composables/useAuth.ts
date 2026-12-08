import { computed, ref } from "vue";
import { clearCode, sendVerificationCode, verifyCode, type MailPurpose } from "../api/authMail";
import { openOrFocusBackendTab } from "../api/shellTabs";
import { acceptsLocalDevSignIn } from "../api/localDevAuth";

export type AuthStatus = "guest" | "signedIn";
export type AuthMode = "login" | "register" | "forgot";
export type AuthProvider = "wechat" | "feishu" | "github" | "email";

/** After successful auth: portal stays put; demo / backend guard continues. */
export type AuthContinue =
  | null
  | { kind: "backend_new_tab" }
  | { kind: "backend_route"; hash?: string };

export type AuthUser = {
  id: string;
  displayName: string;
  email: string | null;
  avatarUrl: string | null;
  provider: AuthProvider;
};

const AUTH_KEY = "mystabx-auth-user";
const BACKEND_HOME_HASH = "/backend/home";

const user = ref<AuthUser | null>(null);
const authOpen = ref(false);
const authMode = ref<AuthMode>("login");
const authFlash = ref("");
const authContinue = ref<AuthContinue>(null);

export function backendHomeUrl(): string {
  return `${window.location.origin}${window.location.pathname}#${BACKEND_HOME_HASH}`;
}

/** Open or focus the 后台 tab (BroadcastChannel + named window). */
export function openBackendInNewTab(): void {
  void openOrFocusBackendTab();
}

function loadUser(): AuthUser | null {
  try {
    const raw = localStorage.getItem(AUTH_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as AuthUser;
    if (!parsed?.id || !parsed?.displayName) return null;
    return parsed;
  } catch {
    return null;
  }
}

function persist(next: AuthUser | null) {
  user.value = next;
  try {
    if (next) localStorage.setItem(AUTH_KEY, JSON.stringify(next));
    else localStorage.removeItem(AUTH_KEY);
  } catch {
    /* ignore */
  }
}

if (user.value == null) {
  user.value = loadUser();
}

const status = computed<AuthStatus>(() => (user.value ? "signedIn" : "guest"));
const isGuest = computed(() => status.value === "guest");
const isSignedIn = computed(() => status.value === "signedIn");

function markRegistered() {
  try {
    localStorage.setItem("mystabx-registered", "1");
  } catch {
    /* ignore */
  }
}

export function useAuth() {
  function openAuth(mode: AuthMode = "login", opts?: { continue?: AuthContinue }) {
    authMode.value = mode;
    authFlash.value = "";
    // Portal login/register omits continue → stay on portal after success.
    authContinue.value = opts?.continue ?? null;
    authOpen.value = true;
  }

  function closeAuth() {
    authOpen.value = false;
    authContinue.value = null;
  }

  function fulfillAuthContinue() {
    const next = authContinue.value;
    authContinue.value = null;
    if (!next) return;
    if (next.kind === "backend_new_tab") {
      openBackendInNewTab();
      return;
    }
    if (next.kind === "backend_route") {
      const hash = next.hash || BACKEND_HOME_HASH;
      window.location.hash = hash.startsWith("#") ? hash.slice(1) : hash;
    }
  }

  function finishSignedIn(flash: string) {
    markRegistered();
    authFlash.value = flash;
    authOpen.value = false;
    fulfillAuthContinue();
  }

  function signInLocal(email: string, password: string) {
    const trimmed = email.trim().toLowerCase();
    if (!trimmed || !trimmed.includes("@")) {
      authFlash.value = "请输入有效邮箱";
      return false;
    }
    // DEV-only: when local test account is configured, enforce its password.
    const localCheck = acceptsLocalDevSignIn(trimmed, password);
    if (localCheck === false) {
      authFlash.value = "本地测试账号密码不正确";
      return false;
    }
    const name = trimmed.split("@")[0] || "user";
    persist({
      id: `local-${trimmed}`,
      displayName: name,
      email: trimmed,
      avatarUrl: null,
      provider: "email",
    });
    finishSignedIn(localCheck === true ? "登录成功（本地测试账号）" : "登录成功（本地 stub）");
    return true;
  }

  async function requestCode(email: string, purpose: MailPurpose) {
    return sendVerificationCode(email, purpose);
  }

  async function registerWithCode(email: string, code: string, password: string) {
    if (password.trim().length < 6) {
      authFlash.value = "密码至少 6 位";
      return false;
    }
    const v = await verifyCode(email, "register", code);
    if (!v.ok) {
      authFlash.value = v.message;
      return false;
    }
    const trimmed = email.trim().toLowerCase();
    const name = trimmed.split("@")[0] || "user";
    persist({
      id: `local-${trimmed}`,
      displayName: name,
      email: trimmed,
      avatarUrl: null,
      provider: "email",
    });
    clearCode(trimmed, "register");
    finishSignedIn("注册成功（邮箱验证 stub）");
    return true;
  }

  async function resetPasswordWithCode(email: string, code: string, password: string) {
    if (password.trim().length < 6) {
      authFlash.value = "新密码至少 6 位";
      return false;
    }
    const v = await verifyCode(email, "reset", code);
    if (!v.ok) {
      authFlash.value = v.message;
      return false;
    }
    clearCode(email, "reset");
    // Stub: no server password store; treat as signed-in with that email
    const trimmed = email.trim().toLowerCase();
    const name = trimmed.split("@")[0] || "user";
    persist({
      id: `local-${trimmed}`,
      displayName: name,
      email: trimmed,
      avatarUrl: null,
      provider: "email",
    });
    finishSignedIn("密码已重置（stub）并登录");
    return true;
  }

  function signInProvider(provider: AuthProvider) {
    if (provider === "email") return;
    const labels: Record<string, string> = {
      wechat: "微信",
      feishu: "飞书",
      github: "GitHub",
    };
    const label = labels[provider] || provider;
    persist({
      id: `${provider}-stub`,
      displayName: `${label}用户`,
      email: null,
      avatarUrl: null,
      provider,
    });
    finishSignedIn(`${label}登录成功（OAuth 占位）`);
  }

  function signOut() {
    persist(null);
    authFlash.value = "";
    authContinue.value = null;
  }

  return {
    user,
    status,
    isGuest,
    isSignedIn,
    authOpen,
    authMode,
    authFlash,
    openAuth,
    closeAuth,
    openBackendInNewTab,
    signInLocal,
    requestCode,
    registerWithCode,
    resetPasswordWithCode,
    signInProvider,
    signOut,
  };
}
