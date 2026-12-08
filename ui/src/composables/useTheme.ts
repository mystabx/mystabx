import { onMounted, ref } from "vue";

const THEME_KEY = "mystabx-theme";

const theme = ref<"light" | "dark">("light");

function applyTheme(next: "light" | "dark") {
  theme.value = next;
  document.documentElement.setAttribute("data-theme", next);
  try {
    localStorage.setItem(THEME_KEY, next);
  } catch {
    /* ignore */
  }
}

function toggleTheme() {
  applyTheme(theme.value === "dark" ? "light" : "dark");
}

function initTheme() {
  let stored: string | null = null;
  try {
    stored = localStorage.getItem(THEME_KEY);
  } catch {
    stored = null;
  }
  if (stored === "light" || stored === "dark") {
    applyTheme(stored);
    return;
  }
  const prefersDark = window.matchMedia?.("(prefers-color-scheme: dark)")?.matches;
  applyTheme(prefersDark ? "dark" : "light");
}

/** Shared theme state for shell chrome (wordmark, toggle). */
export function useTheme() {
  onMounted(() => {
    if (!document.documentElement.getAttribute("data-theme")) initTheme();
  });
  return { theme, applyTheme, toggleTheme, initTheme };
}
