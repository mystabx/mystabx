<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, watch } from "vue";
import {
  MEMBERSHIP_TIERS,
  type BillingCycle,
  type RedeemMode,
  type TierId,
  checkInToday,
  checkoutTotal,
  cycleLabel,
  cycleUnit,
  ensureRegisteredStub,
  hasCheckedInToday,
  loadPointsBalance,
  loadStoredTier,
  priceFor,
  savePointsBalance,
  saveStoredTier,
  tierById,
  yearlySavePercent,
} from "../../api/membership";
import { useAuth } from "../../composables/useAuth";
import { useBackdropDismiss } from "../../composables/useBackdropDismiss";

const open = defineModel<boolean>("open", { default: false });
const { isSignedIn, openAuth } = useAuth();

function dismissMem() {
  open.value = false;
}

const {
  onPointerDown: onBackdropPointerDown,
  onPointerUp: onBackdropPointerUp,
  onPointerCancel: onBackdropPointerCancel,
} = useBackdropDismiss(dismissMem);

const cycle = ref<BillingCycle>("continuous_monthly");
const selected = ref<TierId>("pro");
const redeem = ref<RedeemMode>("none");
const points = ref(0);
const checkedIn = ref(false);
const agree = ref(false);
const payNote = ref("");
const checkinFlash = ref("");

const selectedTier = computed(() => tierById(selected.value));
const listPrice = computed(() => priceFor(selectedTier.value, cycle.value));
const bill = computed(() => checkoutTotal(listPrice.value, points.value, redeem.value));
const unit = computed(() => cycleUnit(cycle.value));
const renewHint = computed(() =>
  cycle.value === "continuous_monthly" ? "自动续费 · 可随时取消（占位）" : "",
);
/** 年费角标：按推荐档 Pro 相对包月×12 的节省比例 */
const yearlySaveBadge = computed(() => yearlySavePercent(tierById("pro")));

function refreshPoints() {
  points.value = loadPointsBalance();
  checkedIn.value = hasCheckedInToday();
}

function onCheckIn() {
  if (!isSignedIn.value) {
    checkinFlash.value = "请先登录后再签到";
    openAuth("login");
    return;
  }
  ensureRegisteredStub();
  const next = checkInToday(10);
  if (next == null) {
    checkinFlash.value = "今日已签到";
    refreshPoints();
    return;
  }
  checkinFlash.value = "+10 积分";
  refreshPoints();
}

function selectTier(id: TierId) {
  selected.value = id;
  payNote.value = "";
}

function confirmPay() {
  if (!agree.value) {
    payNote.value = "请先勾选服务协议";
    return;
  }
  const tier = selectedTier.value;
  const price = listPrice.value;
  if (price <= 0) {
    saveStoredTier("lite");
    payNote.value = "已保持 Lite（免费）";
    return;
  }
  const { spend, total, off } = bill.value;
  if (spend > 0) {
    savePointsBalance(Math.max(0, points.value - spend));
    refreshPoints();
  }
  saveStoredTier(tier.id);
  const cycleText = cycleLabel(cycle.value);
  payNote.value =
    total === 0
      ? `占位：${tier.name}（${cycleText}）已用积分抵扣完成（¥${off}）`
      : `占位：${cycleText} · 应付 ¥${total}${off ? `（已抵 ¥${off}）` : ""} · 扫码支付未接通`;
}

function onKey(e: KeyboardEvent) {
  if (e.key === "Escape" && open.value) dismissMem();
}

watch(open, (v) => {
  if (v) {
    ensureRegisteredStub();
    selected.value = loadStoredTier() === "lite" ? "pro" : loadStoredTier();
    cycle.value = "continuous_monthly";
    refreshPoints();
    payNote.value = "";
    checkinFlash.value = "";
    agree.value = false;
  }
});

onMounted(() => {
  ensureRegisteredStub();
  refreshPoints();
  window.addEventListener("keydown", onKey);
});

onUnmounted(() => {
  window.removeEventListener("keydown", onKey);
});
</script>

<template>
  <Teleport to="body">
    <Transition name="modal-fade">
      <div
        v-if="open"
        class="mem-overlay"
        role="presentation"
        @pointerdown="onBackdropPointerDown"
        @pointerup="onBackdropPointerUp"
        @pointercancel="onBackdropPointerCancel"
      >
        <div
          class="mem-dialog"
          role="dialog"
          aria-modal="true"
          aria-labelledby="mem-title"
        >
        <header class="mem-head">
          <div class="mem-head-copy">
            <p class="mem-kicker">Membership</p>
            <h2 id="mem-title">升级权益方案</h2>
            <p class="mem-sub">选择档位与计费周期，积分可兑折扣或券（本地 stub）。</p>
          </div>
          <div class="mem-head-actions">
            <button type="button" class="mem-close" aria-label="关闭" @click="dismissMem">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true">
                <path d="M6 6l12 12M18 6 6 18" stroke-linecap="round" />
              </svg>
            </button>
          </div>
        </header>

        <div class="mem-toolbar">
          <div class="mem-cycle" role="tablist" aria-label="计费周期">
            <button
              type="button"
              role="tab"
              :aria-selected="cycle === 'continuous_monthly'"
              :class="{ on: cycle === 'continuous_monthly' }"
              @click="cycle = 'continuous_monthly'"
            >
              连续包月
            </button>
            <button
              type="button"
              role="tab"
              :aria-selected="cycle === 'monthly'"
              :class="{ on: cycle === 'monthly' }"
              @click="cycle = 'monthly'"
            >
              包月
            </button>
            <button
              type="button"
              role="tab"
              :aria-selected="cycle === 'yearly'"
              :class="{ on: cycle === 'yearly' }"
              @click="cycle = 'yearly'"
            >
              年费
              <span v-if="yearlySaveBadge > 0" class="mem-save">省约 {{ yearlySaveBadge }}%</span>
            </button>
          </div>

          <div class="mem-points" aria-live="polite">
            <div class="mem-points-bal">
              <span class="lbl">积分</span>
              <b>{{ points }}</b>
              <span v-if="checkinFlash" class="flash">{{ checkinFlash }}</span>
            </div>
            <button
              type="button"
              class="mem-checkin"
              :disabled="checkedIn"
              @click="onCheckIn"
            >
              {{ checkedIn ? "今日已签到" : "每日签到 +10" }}
            </button>
          </div>
        </div>
        <p
          class="mem-renew-hint"
          :class="{ empty: !renewHint }"
          :aria-hidden="!renewHint"
        >{{ renewHint || "\u00a0" }}</p>

        <div class="mem-tiers" role="list">
          <button
            v-for="t in MEMBERSHIP_TIERS"
            :key="t.id"
            type="button"
            class="mem-tier"
            role="listitem"
            :class="{ on: selected === t.id, hi: t.highlight }"
            @click="selectTier(t.id)"
          >
            <span class="name">{{ t.name }}</span>
            <span class="tag">{{ t.tagline }}</span>
            <span class="price">
              <template v-if="priceFor(t, cycle) === 0">免费</template>
              <template v-else>
                <em>¥</em>{{ priceFor(t, cycle)
                }}<small>/{{ unit }}</small>
              </template>
            </span>
            <span v-if="t.highlight" class="badge">推荐</span>
          </button>
        </div>

        <div class="mem-body">
          <section class="mem-benefits" aria-labelledby="mem-ben-h">
            <h3 id="mem-ben-h">{{ selectedTier.name }} 权益</h3>
            <ul>
              <li v-for="b in selectedTier.benefits" :key="b">{{ b }}</li>
            </ul>
          </section>

          <section class="mem-checkout" aria-labelledby="mem-pay-h">
            <h3 id="mem-pay-h">结算</h3>

            <div class="mem-redeem" role="radiogroup" aria-label="积分兑换">
              <label>
                <input v-model="redeem" type="radio" value="none" />
                不使用积分
              </label>
              <label>
                <input v-model="redeem" type="radio" value="discount" />
                兑折扣（100 积分 = ¥1，最高 30%）
              </label>
              <label>
                <input v-model="redeem" type="radio" value="coupon" />
                兑券（500 积分 = ¥20，满 ¥49）
              </label>
            </div>

            <div class="mem-sum">
              <div>
                <span>标价 · {{ cycleLabel(cycle) }}</span>
                <b>¥{{ listPrice }}</b>
              </div>
              <div>
                <span>{{ bill.label }}</span>
                <b v-if="bill.off">−¥{{ bill.off }}</b>
                <b v-else>—</b>
              </div>
              <div class="due">
                <span>应付</span>
                <b>¥{{ bill.total }}</b>
              </div>
            </div>

            <div class="mem-qr" aria-hidden="true">
              <div class="qr-box">
                <span>扫码支付</span>
                <small>占位 · 未接通</small>
              </div>
              <p>支付能力为 stub：确认后只更新本地档位与积分。</p>
            </div>

            <label class="mem-agree">
              <input v-model="agree" type="checkbox" />
              我已阅读并同意《会员服务协议》与《自动续费说明》（占位）
            </label>

            <button type="button" class="mem-pay" @click="confirmPay">
              {{ listPrice === 0 ? "保持 Lite" : `确认升级 · ¥${bill.total}` }}
            </button>
            <p v-if="payNote" class="mem-note" role="status">{{ payNote }}</p>
          </section>
        </div>
        </div>
      </div>
    </Transition>
  </Teleport>
</template>
