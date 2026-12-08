import { onMounted, onUnmounted } from "vue";

/**
 * Fast mouse moves on sidebar/nav can be interpreted as HTML drag.
 * Block dragstart on interactive chrome (links, buttons, nav items).
 */
export function useNoDragChrome(rootSelector = ".app-shell") {
  function onDragStart(e: Event) {
    const el = e.target;
    if (!(el instanceof Element)) return;
    if (el.closest("a, button, .side-a, .side-nav, .side-promo, .user-pill, .user-chip, .user-menu, .head, .auth-actions")) {
      e.preventDefault();
    }
  }

  onMounted(() => {
    const root = document.querySelector(rootSelector) || document;
    root.addEventListener("dragstart", onDragStart, true);
  });

  onUnmounted(() => {
    const root = document.querySelector(rootSelector) || document;
    root.removeEventListener("dragstart", onDragStart, true);
  });
}
