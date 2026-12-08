<script setup lang="ts">
/**
 * 「数据」— 主力合约目录 + 行情终端三栏（无下单）。
 * Reuses MarketsPage with listMode=all (主力-only left list).
 */
import MarketsPage from "../markets/MarketsPage.vue";
</script>

<template>
  <MarketsPage list-mode="all" />
</template>
