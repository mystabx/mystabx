import { computed, ref } from "vue";
import { clearCode, sendVerificationCode, verifyCode, type MailPurpose } from "../api/authMail";
import { openOrFocusBackendTab } from "../api/shellTabs";
import { acceptsLocalDevSignIn } from "../api/localDevAuth";

export type AuthStatus = "guest" | "signedIn";
export type AuthMode = "login" | "register" | "forgot";
export type AuthProvider = "wechat" | "feishu" | "github" | "email";
/** Run after a successful sign-in; cleared on dismiss without success. */
export type PostAuthAction = "open-backend";

export type AuthUser = {
  id: string;
  displayName: string;
  email: string | null;
  avatarUrl: string | null;
  provider: AuthProvider;
};

const AUTH_KEY = "mystabx-auth-user";

const user = ref<AuthUser | null>(null);
const authOpen = ref(false);
const authMode = ref<AuthMode>("login");
const authFlash = ref("");
const postAuthAction = ref<PostAuthAction | null>(null);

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
  function openAuth(mode: AuthMode = "login", after?: PostAuthAction | null) {
    authMode.value = mode;
    authFlash.value = "";
    postAuthAction.value = after ?? null;
    authOpen.value = true;
  }

  function setPostAuthAction(action: PostAuthAction | null) {
    postAuthAction.value = action;
  }

  function closeAuth() {
    authOpen.value = false;
    // Dismiss without success → do not open 后台.
    postAuthAction.value = null;
  }

  function finishSignIn() {
    authOpen.value = false;
    const action = postAuthAction.value;
    postAuthAction.value = null;
    // Portal tab stays; open or focus 后台 when requested (量化平台演示).
    if (action === "open-backend") {
      void openOrFocusBackendTab();
    }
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
    markRegistered();
    authFlash.value = localCheck === true ? "登录成功（本地测试账号）" : "登录成功（本地 stub）";
    finishSignIn();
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
    markRegistered();
    authFlash.value = "注册成功（邮箱验证 stub）";
    finishSignIn();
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
    markRegistered();
    authFlash.value = "密码已重置（stub）并登录";
    finishSignIn();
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
    markRegistered();
    authFlash.value = `${label}登录成功（OAuth 占位）`;
    finishSignIn();
  }

  function signOut() {
    persist(null);
    authFlash.value = "";
    postAuthAction.value = null;
  }

  return {
    user,
    status,
    isGuest,
    isSignedIn,
    authOpen,
    authMode,
    authFlash,
    postAuthAction,
    openAuth,
    setPostAuthAction,
    closeAuth,
    signInLocal,
    requestCode,
    registerWithCode,
    resetPasswordWithCode,
    signInProvider,
    signOut,
  };
}
