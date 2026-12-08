import { onMounted, ref } from "vue";

const THEME_KEY = "mystabx-theme";

export type ThemeMode = "light" | "dark";
/** Stored preference: explicit light/dark, or follow OS. */
export type ThemePreference = ThemeMode | "system";

const theme = ref<ThemeMode>("light");
const themePreference = ref<ThemePreference>("system");

let mediaBound = false;

function resolveSystem(): ThemeMode {
  return window.matchMedia?.("(prefers-color-scheme: dark)")?.matches ? "dark" : "light";
}

function applyResolved(next: ThemeMode) {
  theme.value = next;
  document.documentElement.setAttribute("data-theme", next);
}

function persistPreference(pref: ThemePreference) {
  try {
    localStorage.setItem(THEME_KEY, pref);
  } catch {
    /* ignore */
  }
}

function onSystemChange() {
  if (themePreference.value !== "system") return;
  applyResolved(resolveSystem());
}

function bindSystemListener() {
  if (mediaBound || typeof window === "undefined" || !window.matchMedia) return;
  const media = window.matchMedia("(prefers-color-scheme: dark)");
  media.addEventListener?.("change", onSystemChange);
  const legacy = media as MediaQueryList & { addListener?: (cb: () => void) => void };
  legacy.addListener?.(onSystemChange);
  mediaBound = true;
}

function setThemePreference(pref: ThemePreference) {
  themePreference.value = pref;
  persistPreference(pref);
  applyResolved(pref === "system" ? resolveSystem() : pref);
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
}

/** Shared theme state for shell chrome (wordmark, toggle, UserMenu). */
export function useTheme() {
  onMounted(() => {
    if (!document.documentElement.getAttribute("data-theme")) initTheme();
    else bindSystemListener();
  });
  return {
    theme,
    themePreference,
    applyTheme,
    setThemePreference,
    toggleTheme,
    initTheme,
  };
}
