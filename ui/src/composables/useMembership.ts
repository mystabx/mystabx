import { computed, ref, watch } from "vue";
import {
  ensureRegisteredStub,
  loadPointsBalance,
  loadStoredTier,
  tierById,
  type TierId,
} from "../api/membership";

const upgradeOpen = ref(false);
const pointsBalance = ref(0);
const currentTierId = ref<TierId>(loadStoredTier());

ensureRegisteredStub();
pointsBalance.value = loadPointsBalance();
currentTierId.value = loadStoredTier();

const currentTierName = computed(() => tierById(currentTierId.value).name);

function refreshMembership() {
  pointsBalance.value = loadPointsBalance();
  currentTierId.value = loadStoredTier();
}

watch(upgradeOpen, (v) => {
  if (!v) refreshMembership();
});

export function useMembership() {
  function openUpgrade(e?: Event) {
    e?.preventDefault();
    ensureRegisteredStub();
    refreshMembership();
    upgradeOpen.value = true;
  }

  function refreshPoints() {
    pointsBalance.value = loadPointsBalance();
  }

  function refreshTier() {
    currentTierId.value = loadStoredTier();
  }

  return {
    upgradeOpen,
    pointsBalance,
    currentTierId,
    currentTierName,
    openUpgrade,
    refreshPoints,
    refreshTier,
    refreshMembership,
  };
}
