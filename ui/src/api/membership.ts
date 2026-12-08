/** Membership upgrade + daily check-in points (localStorage stub until auth/pay). */

/** continuous_monthly = 连续包月（默认）；monthly = 包月；yearly = 年费 */
export type BillingCycle = "continuous_monthly" | "monthly" | "yearly";
/** Three tiers only — Pro+ removed. */
export type TierId = "lite" | "pro" | "ultra";
export type RedeemMode = "none" | "discount" | "coupon";

export type MembershipTier = {
  id: TierId;
  name: string;
  tagline: string;
  /** 连续包月（自动续费，低于包月） */
  continuousMonthly: number;
  /** 单次包月 */
  monthly: number;
  /** 年费总价（折算月均低于连续包月） */
  yearly: number;
  highlight?: boolean;
  benefits: string[];
};

export function cycleUnit(cycle: BillingCycle): "月" | "年" {
  return cycle === "yearly" ? "年" : "月";
}

export function cycleLabel(cycle: BillingCycle): string {
  if (cycle === "continuous_monthly") return "连续包月";
  if (cycle === "yearly") return "年费";
  return "包月";
}

export const MEMBERSHIP_TIERS: MembershipTier[] = [
  {
    id: "lite",
    name: "Lite",
    tagline: "入门浏览",
    continuousMonthly: 0,
    monthly: 0,
    yearly: 0,
    benefits: [
      "公开知识目录只读浏览",
      "仿真行情示例（mock / 本机）",
      "每日签到积分",
      "搭建手册精选章节",
    ],
  },
  {
    id: "pro",
    name: "Pro",
    tagline: "动手搭建",
    continuousMonthly: 59,
    monthly: 69,
    yearly: 468,
    highlight: true,
    benefits: [
      "含 Lite 全部权益",
      "完整搭建指南与检查清单",
      "CTP 仿真对接模板下载",
      "回测 / 风控专题与代码示例",
      "命令与配置模板库",
      "积分兑折扣或优惠券",
    ],
  },
  {
    id: "ultra",
    name: "Ultra",
    tagline: "全站参考",
    continuousMonthly: 149,
    monthly: 169,
    yearly: 1908,
    benefits: [
      "含 Pro 全部权益",
      "实盘前检查与风控专章",
      "接口约定与 schemas 全量",
      "优先文档更新推送（占位）",
      "一对一搭建答疑额度（占位）",
      "积分双倍签到（占位）",
    ],
  },
];

const POINTS_KEY = "mystabx-points-balance";
const CHECKIN_KEY = "mystabx-points-checkin-day";
const TIER_KEY = "mystabx-membership-tier";
const REGISTERED_KEY = "mystabx-registered";

/** Stub: treat as registered after first visit so check-in is usable without auth. */
export function ensureRegisteredStub(): void {
  try {
    if (!localStorage.getItem(REGISTERED_KEY)) {
      localStorage.setItem(REGISTERED_KEY, "1");
    }
  } catch {
    /* ignore */
  }
}

export function isRegisteredStub(): boolean {
  try {
    return localStorage.getItem(REGISTERED_KEY) === "1";
  } catch {
    return false;
  }
}

export function loadPointsBalance(): number {
  try {
    const raw = localStorage.getItem(POINTS_KEY);
    const n = raw == null ? 0 : Number(raw);
    return Number.isFinite(n) && n >= 0 ? Math.floor(n) : 0;
  } catch {
    return 0;
  }
}

export function savePointsBalance(n: number): void {
  try {
    localStorage.setItem(POINTS_KEY, String(Math.max(0, Math.floor(n))));
  } catch {
    /* ignore */
  }
}

function todayKey(): string {
  const d = new Date();
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, "0");
  const day = String(d.getDate()).padStart(2, "0");
  return `${y}-${m}-${day}`;
}

export function hasCheckedInToday(): boolean {
  try {
    return localStorage.getItem(CHECKIN_KEY) === todayKey();
  } catch {
    return false;
  }
}

/** Daily check-in: +10 points once per local calendar day. Returns new balance or null if already done. */
export function checkInToday(award = 10): number | null {
  if (!isRegisteredStub()) return null;
  if (hasCheckedInToday()) return null;
  const next = loadPointsBalance() + award;
  savePointsBalance(next);
  try {
    localStorage.setItem(CHECKIN_KEY, todayKey());
  } catch {
    /* ignore */
  }
  return next;
}

export function loadStoredTier(): TierId {
  try {
    const t = localStorage.getItem(TIER_KEY);
    if (t === "lite" || t === "pro" || t === "ultra") return t;
    // Legacy Pro+ → Pro
    if (t === "pro_plus") return "pro";
  } catch {
    /* ignore */
  }
  return "lite";
}

export function saveStoredTier(id: TierId): void {
  try {
    localStorage.setItem(TIER_KEY, id);
  } catch {
    /* ignore */
  }
}

export function tierById(id: TierId): MembershipTier {
  return MEMBERSHIP_TIERS.find((t) => t.id === id) || MEMBERSHIP_TIERS[0];
}

export function priceFor(tier: MembershipTier, cycle: BillingCycle): number {
  if (cycle === "yearly") return tier.yearly;
  if (cycle === "continuous_monthly") return tier.continuousMonthly;
  return tier.monthly;
}

/** 相对「包月×12」的年费节省百分比（用于年费角标）。 */
export function yearlySavePercent(tier: MembershipTier): number {
  const full = tier.monthly * 12;
  if (full <= 0 || tier.yearly <= 0) return 0;
  return Math.max(0, Math.round((1 - tier.yearly / full) * 100));
}

/** Points → discount yuan: 100 pts = ¥1, capped at 30% of list price. */
export function discountFromPoints(points: number, listPrice: number): { spend: number; yuan: number } {
  if (listPrice <= 0 || points <= 0) return { spend: 0, yuan: 0 };
  const maxYuan = Math.floor(listPrice * 0.3);
  const yuan = Math.min(Math.floor(points / 100), maxYuan);
  return { spend: yuan * 100, yuan };
}

/** Coupon stub: 500 pts → ¥20 off once, only if list ≥ ¥49. */
export function couponFromPoints(points: number, listPrice: number): { spend: number; yuan: number } {
  if (listPrice < 49 || points < 500) return { spend: 0, yuan: 0 };
  return { spend: 500, yuan: 20 };
}

export function checkoutTotal(
  listPrice: number,
  points: number,
  mode: RedeemMode,
): { total: number; spend: number; off: number; label: string } {
  if (mode === "discount") {
    const { spend, yuan } = discountFromPoints(points, listPrice);
    return {
      total: Math.max(0, listPrice - yuan),
      spend,
      off: yuan,
      label: yuan > 0 ? `积分抵扣 ¥${yuan}` : "积分不足抵扣",
    };
  }
  if (mode === "coupon") {
    const { spend, yuan } = couponFromPoints(points, listPrice);
    return {
      total: Math.max(0, listPrice - yuan),
      spend,
      off: yuan,
      label: yuan > 0 ? `兑换优惠券 −¥${yuan}` : "积分不足兑券（需 500）",
    };
  }
  return { total: listPrice, spend: 0, off: 0, label: "不使用积分" };
}
