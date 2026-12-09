<script setup lang="ts">
import { computed, onMounted, onUnmounted } from "vue";
import { useMessages } from "../../composables/useMessages";

const { messages, inboxOpen, inboxAnchor, closeInbox, markRead } = useMessages();

const panelStyle = computed(() => {
  const a = inboxAnchor.value;
  const width = 320;
  const gap = 8;
  if (!a) {
    return { top: "56px", right: "16px" } as Record<string, string>;
  }
  const left = Math.min(
    Math.max(12, a.right - width),
    typeof window !== "undefined" ? window.innerWidth - width - 12 : a.right - width,
  );
  return {
    left: `${left}px`,
    top: `${a.bottom + gap}px`,
    right: "auto",
  };
});

function onItemClick(id: string) {
  markRead(id);
}

function onDocPointer(e: PointerEvent) {
  if (!inboxOpen.value) return;
  const t = e.target as HTMLElement | null;
  if (!t) return;
  if (t.closest(".msg-popover") || t.closest(".msg-inbox-btn")) return;
  closeInbox();
}

function onKey(e: KeyboardEvent) {
  if (e.key === "Escape" && inboxOpen.value) closeInbox();
}

onMounted(() => {
  window.addEventListener("pointerdown", onDocPointer, true);
  window.addEventListener("keydown", onKey);
});

onUnmounted(() => {
  window.removeEventListener("pointerdown", onDocPointer, true);
  window.removeEventListener("keydown", onKey);
});
</script>

<template>
  <Teleport to="body">
    <Transition name="popover-fade">
      <div
        v-if="inboxOpen"
        class="msg-popover"
        role="dialog"
        aria-label="消息"
        :style="panelStyle"
      >
        <header class="msg-pop-head">
          <h2 class="msg-pop-title">消息</h2>
          <button type="button" class="msg-pop-close" aria-label="关闭消息" @click="closeInbox">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
              <path d="M6 6l12 12M18 6 6 18" stroke-linecap="round" />
            </svg>
          </button>
        </header>

        <ul v-if="messages.length" class="msg-pop-list" role="list">
          <li v-for="m in messages" :key="m.id">
            <button
              type="button"
              class="msg-pop-item"
              :class="{ unread: !m.read }"
              @click="onItemClick(m.id)"
            >
              <span class="msg-pop-item-title">{{ m.title }}</span>
              <span class="msg-pop-item-body">{{ m.body }}</span>
              <span class="msg-pop-item-time">{{ m.timeLabel }}</span>
            </button>
          </li>
        </ul>
        <p v-else class="msg-pop-empty">暂无消息</p>
      </div>
    </Transition>
  </Teleport>
</template>
