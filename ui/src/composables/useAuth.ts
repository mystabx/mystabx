import { computed, ref } from "vue";

export type AuthStatus = "guest" | "signedIn";
export type AuthMode = "login" | "register";
export type AuthProvider = "wechat" | "feishu" | "github" | "email";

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

// hydrate once
if (user.value == null) {
  user.value = loadUser();
}

const status = computed<AuthStatus>(() => (user.value ? "signedIn" : "guest"));
const isGuest = computed(() => status.value === "guest");
const isSignedIn = computed(() => status.value === "signedIn");

export function useAuth() {
  function openAuth(mode: AuthMode = "login") {
    authMode.value = mode;
    authFlash.value = "";
    authOpen.value = true;
  }

  function closeAuth() {
    authOpen.value = false;
  }

  function signInLocal(email: string, _password: string, mode: AuthMode) {
    const trimmed = email.trim().toLowerCase();
    if (!trimmed || !trimmed.includes("@")) {
      authFlash.value = "请输入有效邮箱";
      return false;
    }
    const name = trimmed.split("@")[0] || "user";
    persist({
      id: `local-${trimmed}`,
      displayName: mode === "register" ? name : name,
      email: trimmed,
      avatarUrl: null,
      provider: "email",
    });
    // mark registered for membership check-in stub
    try {
      localStorage.setItem("mystabx-registered", "1");
    } catch {
      /* ignore */
    }
    authFlash.value = mode === "register" ? "注册成功（本地 stub）" : "登录成功（本地 stub）";
    authOpen.value = false;
    return true;
  }

  function signInProvider(provider: AuthProvider) {
    if (provider === "email") return;
    const labels: Record<string, string> = {
      wechat: "微信",
      feishu: "飞书",
      github: "GitHub",
    };
    // Stub: pretend OAuth succeeded with a demo identity
    const label = labels[provider] || provider;
    persist({
      id: `${provider}-stub`,
      displayName: `${label}用户`,
      email: null,
      avatarUrl: null,
      provider,
    });
    try {
      localStorage.setItem("mystabx-registered", "1");
    } catch {
      /* ignore */
    }
    authFlash.value = `${label}登录成功（OAuth 占位）`;
    authOpen.value = false;
  }

  function signOut() {
    persist(null);
    authFlash.value = "";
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
    signInLocal,
    signInProvider,
    signOut,
  };
}
