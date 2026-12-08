import { ref, watch } from "vue";
import { ensureRegisteredStub, loadPointsBalance } from "../api/membership";

const upgradeOpen = ref(false);
const pointsBalance = ref(0);

ensureRegisteredStub();
pointsBalance.value = loadPointsBalance();

watch(upgradeOpen, (v) => {
  if (!v) pointsBalance.value = loadPointsBalance();
});

export function useMembership() {
  function openUpgrade(e?: Event) {
    e?.preventDefault();
    ensureRegisteredStub();
    pointsBalance.value = loadPointsBalance();
    upgradeOpen.value = true;
  }

  function refreshPoints() {
    pointsBalance.value = loadPointsBalance();
  }

  return { upgradeOpen, pointsBalance, openUpgrade, refreshPoints };
}
