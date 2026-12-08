import { onMounted, onUnmounted, ref } from "vue";

const chromeGlass = ref(false);
let scrollTicking = false;
let listeners = 0;

function onScrollChrome() {
  const y = window.scrollY || 0;
  chromeGlass.value = y > 12;
}

function onScrollRaf() {
  if (scrollTicking) return;
  scrollTicking = true;
  requestAnimationFrame(() => {
    onScrollChrome();
    scrollTicking = false;
  });
}

/** Sticky chrome glass once scrolled past the top. Shared by SideBar + TopBar. */
export function useChromeGlass() {
  onMounted(() => {
    listeners += 1;
    if (listeners === 1) {
      window.addEventListener("scroll", onScrollRaf, { passive: true });
      onScrollChrome();
    }
  });
  onUnmounted(() => {
    listeners = Math.max(0, listeners - 1);
    if (listeners === 0) {
      window.removeEventListener("scroll", onScrollRaf);
    }
  });
  return { chromeGlass };
}
