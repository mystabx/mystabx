import { onMounted, ref } from "vue";

const THEME_KEY = "mystabx-theme";

export type ThemeMode = "light" | "dark";
/** Stored preference: explicit light/dark, or follow OS. */
export type ThemePreference = ThemeMode | "system";

const theme = ref<ThemeMode>("light");
const themePreference = ref<ThemePreference>("system");

let media: MediaQueryList | null = null;
let mediaBound = false;

function resolveSystem(): ThemeMode {
  if (typeof window === "undefined" || !window.matchMedia) return "light";
  return window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
}

function applyResolved(next: ThemeMode) {
  theme.value = next;
  const root = document.documentElement;
  root.setAttribute("data-theme", next);
  // Hint native form controls / scrollbars to match the resolved mode.
  root.style.colorScheme = next;
}

function persistPreference(pref: ThemePreference) {
  try {
    localStorage.setItem(THEME_KEY, pref);
  } catch {
    /* ignore */
  }
}

function onSystemChange(ev?: MediaQueryListEvent | MediaQueryList) {
  if (themePreference.value !== "system") return;
  const matches =
    ev && typeof (ev as MediaQueryListEvent).matches === "boolean"
      ? (ev as MediaQueryListEvent).matches
      : resolveSystem() === "dark";
  applyResolved(matches ? "dark" : "light");
}

function bindSystemListener() {
  if (mediaBound || typeof window === "undefined" || !window.matchMedia) return;
  media = window.matchMedia("(prefers-color-scheme: dark)");
  // Prefer modern API; fall back to legacy addListener — never both.
  if (typeof media.addEventListener === "function") {
    media.addEventListener("change", onSystemChange);
  } else {
    const legacy = media as MediaQueryList & {
      addListener?: (cb: (this: MediaQueryList, ev: MediaQueryListEvent) => void) => void;
    };
    legacy.addListener?.(onSystemChange);
  }
  mediaBound = true;
}

/** Re-read OS preference and apply when preference is `system`. */
function syncFromSystem() {
  if (themePreference.value !== "system") return;
  applyResolved(resolveSystem());
}

function setThemePreference(pref: ThemePreference) {
  themePreference.value = pref;
  persistPreference(pref);
  if (pref === "system") {
    bindSystemListener();
    applyResolved(resolveSystem());
    return;
  }
  applyResolved(pref);
}

function applyTheme(next: ThemeMode) {
  setThemePreference(next);
}

function toggleTheme() {
  setThemePreference(theme.value === "dark" ? "light" : "dark");
}

function initTheme() {
  let stored: string | null = null;
  try {
    stored = localStorage.getItem(THEME_KEY);
  } catch {
    stored = null;
  }
  if (stored === "light" || stored === "dark" || stored === "system") {
    setThemePreference(stored);
  } else {
    setThemePreference("system");
  }
  bindSystemListener();
  // If already on system, ensure we match the live OS value after bind.
  syncFromSystem();
}

/** Shared theme state for shell chrome (wordmark, toggle, UserMenu). */
export function useTheme() {
  onMounted(() => {
    if (!document.documentElement.getAttribute("data-theme")) initTheme();
    else {
      bindSystemListener();
      syncFromSystem();
    }
  });
  return {
    theme,
    themePreference,
    applyTheme,
    setThemePreference,
    syncFromSystem,
    toggleTheme,
    initTheme,
  };
}
