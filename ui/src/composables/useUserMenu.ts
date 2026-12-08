import { ref } from "vue";
import { useMembership } from "./useMembership";

export type UserMenuAnchor = {
  top: number;
  bottom: number;
  left: number;
  right: number;
  width: number;
  height: number;
};

const menuOpen = ref(false);
const anchor = ref<UserMenuAnchor | null>(null);
/** Prefer opening upward when the trigger sits in the lower half of the viewport. */
const preferUp = ref(true);

function rectToAnchor(r: DOMRect): UserMenuAnchor {
  return {
    top: r.top,
    bottom: r.bottom,
    left: r.left,
    right: r.right,
    width: r.width,
    height: r.height,
  };
}

export function useUserMenu() {
  const { refreshPoints } = useMembership();

  function openUserMenu(e?: Event) {
    e?.preventDefault();
    e?.stopPropagation();
    const el = e?.currentTarget as HTMLElement | undefined;
    if (el) {
      const r = el.getBoundingClientRect();
      anchor.value = rectToAnchor(r);
      preferUp.value = r.top > window.innerHeight * 0.45;
    }
    refreshPoints();
    menuOpen.value = true;
  }

  function closeUserMenu() {
    menuOpen.value = false;
  }

  function toggleUserMenu(e?: Event) {
    if (menuOpen.value) closeUserMenu();
    else openUserMenu(e);
  }

  return {
    menuOpen,
    anchor,
    preferUp,
    openUserMenu,
    closeUserMenu,
    toggleUserMenu,
  };
}
