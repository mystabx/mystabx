<script setup lang="ts">
/**
 * Reusable env / md status chip for future debug/admin surfaces.
 * Not mounted on the main homepage topbar.
 */
import { useEnvChip } from "../../composables/useEnvChip";

const { wsDetail, envLabel, envBadgeClass, envBadgeText, mdSourceLabel } = useEnvChip();
</script>

<template>
  <div
    class="quote-chip env-chip"
    :title="wsDetail + (mdSourceLabel ? ` · md ${mdSourceLabel}` : '')"
    aria-live="polite"
    aria-label="当前运行环境"
  >
    <span class="q-label">环境</span>
    <span class="q-last">{{ envLabel }}</span>
    <span class="q-badge" :class="envBadgeClass">{{ envBadgeText }}</span>
    <span v-if="mdSourceLabel" class="q-detail">md·{{ mdSourceLabel }}</span>
  </div>
</template>
