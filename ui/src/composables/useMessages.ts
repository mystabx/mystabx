import { computed, ref } from "vue";

export type AppMessage = {
  id: string;
  title: string;
  body: string;
  /** Relative / short time label for the list (mock until API). */
  timeLabel: string;
  createdAt: number;
  read: boolean;
};

export type MessagesAnchor = {
  top: number;
  bottom: number;
  left: number;
  right: number;
  width: number;
  height: number;
};

/** Sample inbox until a real notifications API is wired. */
const MOCK_MESSAGES: AppMessage[] = [
  {
    id: "m1",
    title: "欢迎使用 mystabx",
    body: "顶栏消息信封与用户菜单「消息」可查看站内通知；后续将接入真实推送。",
    timeLabel: "刚刚",
    createdAt: Date.now() - 5 * 60_000,
    read: false,
  },
  {
    id: "m2",
    title: "权益与积分提醒",
    body: "每日签到可领取积分；升级 Lite / Pro / Ultra 可解锁更多搭建手册章节。",
    timeLabel: "今天 09:12",
    createdAt: Date.now() - 3 * 3_600_000,
    read: false,
  },
  {
    id: "m3",
    title: "行情演示可用",
    body: "登录后点「量化平台演示」进入后台，在行情页查看自选与盘口。",
    timeLabel: "昨天",
    createdAt: Date.now() - 26 * 3_600_000,
    read: true,
  },
];

const messages = ref<AppMessage[]>(MOCK_MESSAGES.map((m) => ({ ...m })));
const inboxOpen = ref(false);
const inboxAnchor = ref<MessagesAnchor | null>(null);

function rectToAnchor(r: DOMRect): MessagesAnchor {
  return {
    top: r.top,
    bottom: r.bottom,
    left: r.left,
    right: r.right,
    width: r.width,
    height: r.height,
  };
}

export function useMessages() {
  const unreadCount = computed(() => messages.value.filter((m) => !m.read).length);
  const hasUnread = computed(() => unreadCount.value > 0);

  function openInbox(e?: Event) {
    e?.preventDefault();
    e?.stopPropagation();
    const el = e?.currentTarget as HTMLElement | undefined;
    if (el) {
      inboxAnchor.value = rectToAnchor(el.getBoundingClientRect());
    } else {
      inboxAnchor.value = null;
    }
    inboxOpen.value = true;
    markAllRead();
  }

  function closeInbox() {
    inboxOpen.value = false;
  }

  function toggleInbox(e?: Event) {
    if (inboxOpen.value) closeInbox();
    else openInbox(e);
  }

  function markRead(id: string) {
    const hit = messages.value.find((m) => m.id === id);
    if (hit && !hit.read) hit.read = true;
  }

  function markAllRead() {
    for (const m of messages.value) m.read = true;
  }

  return {
    messages,
    inboxOpen,
    inboxAnchor,
    unreadCount,
    hasUnread,
    openInbox,
    closeInbox,
    toggleInbox,
    markRead,
    markAllRead,
  };
}
