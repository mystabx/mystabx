<script setup lang="ts">
defineProps<{ name: string }>();
</script>

<template>
  <!--
    Minimal 24×24 stroke set for the left nav (IA slugs + legacy aliases).
    Shared weight: 1.75, round caps/joins, no fills.
  -->
  <svg
    class="icon"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="1.75"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
  >
    <template v-if="name === 'home'">
      <path d="M4 10.5 12 4l8 6.5" />
      <path d="M6 9.75V20h12V9.75" />
    </template>

    <!-- brokers: classical pediment + 3 columns + base (Brokers / landmark) -->
    <template v-else-if="name === 'broker' || name === 'brokers'">
      <path d="M4 10 12 3.75 20 10" />
      <path d="M4.75 10h14.5" />
      <path d="M7.5 10v7.25M12 10v7.25M16.5 10v7.25" />
      <path d="M5.25 17.25h13.5" />
      <path d="M3.5 20h17" />
    </template>

    <!-- star / watchlist -->
    <template v-else-if="name === 'star' || name === 'watchlist'">
      <path
        d="M12 3.6 14.2 9.1l5.9.5-4.5 3.9 1.4 5.7L12 16.4l-4.9 2.8 1.4-5.7-4.5-3.9 5.9-.5L12 3.6Z"
      />
    </template>

    <!-- marketdata -->
    <template v-else-if="name === 'marketdata'">
      <path d="M4 19.5h16" />
      <path d="M7 16.5V10" />
      <path d="M12 16.5V7" />
      <path d="M17 16.5v-5" />
    </template>

    <!-- trading -->
    <template v-else-if="name === 'trading'">
      <path d="M4 15.5 9.5 10l3.5 3.5L20 6.5" />
      <path d="M14.5 6.5H20v5.5" />
    </template>

    <!-- risk -->
    <template v-else-if="name === 'risk'">
      <path d="M12 3.5 19.5 7v5.2c0 4.3-3 7.3-7.5 8.8-4.5-1.5-7.5-4.5-7.5-8.8V7L12 3.5Z" />
      <path d="M12 11v3.5M12 8.5h.01" />
    </template>

    <!-- backtest -->
    <template v-else-if="name === 'backtest'">
      <path d="M4.5 12a7.5 7.5 0 1 0 2.2-5.3" />
      <path d="M4.5 4.5v4h4" />
      <path d="M12 8.5V12l2.8 1.7" />
    </template>

    <!-- guides (was spark / skills) -->
    <template v-else-if="name === 'guides' || name === 'spark'">
      <path d="M12 3.5 13.4 9.1 19 10.5 13.4 11.9 12 17.5 10.6 11.9 5 10.5 10.6 9.1Z" />
    </template>

    <!-- examples (was lib) -->
    <template v-else-if="name === 'examples' || name === 'lib'">
      <path d="M5 5h2.5v14H5z" />
      <path d="M10 5h2.5v14H10z" />
      <path d="M15 7h2.5v12H15z" />
    </template>

    <!-- commands -->
    <template v-else-if="name === 'commands' || name === 'slash'">
      <path d="M5 7l6 5-6 5" />
      <path d="M12 17h7" />
    </template>

    <!-- config -->
    <template v-else-if="name === 'config' || name === 'gear'">
      <path d="M5 8h8M17 8h2" />
      <path d="M5 16h2M11 16h8" />
      <circle cx="15.5" cy="8" r="2" />
      <circle cx="8.5" cy="16" r="2" />
    </template>

    <!-- api (was server / mcp) -->
    <template v-else-if="name === 'api' || name === 'server'">
      <rect x="3.5" y="3.5" width="17" height="7" rx="1.5" />
      <rect x="3.5" y="13.5" width="17" height="7" rx="1.5" />
      <path d="M7 7h2M7 17h2" />
    </template>

    <!-- topics -->
    <template v-else-if="name === 'topics' || name === 'stack'">
      <path d="M12 3.5 4.5 7.5 12 11.5 19.5 7.5Z" />
      <path d="M4.5 12.25 12 16.25 19.5 12.25" />
      <path d="M4.5 16.75 12 20.75 19.5 16.75" />
    </template>

    <template v-else-if="name === 'learn'">
      <path d="M12 6.25c-2.2-1.4-5.2-1.9-8-1.4v11.8c2.8-.5 5.8 0 8 1.4 2.2-1.4 5.2-1.9 8-1.4V4.85c-2.8-.5-5.8 0-8 1.4Z" />
      <path d="M12 6.25v11.8" />
    </template>

    <template v-else-if="name === 'users' || name === 'community'">
      <path d="M15.5 20.5v-1.7a3.5 3.5 0 0 0-3.5-3.5H6.5a3.5 3.5 0 0 0-3.5 3.5v1.7" />
      <circle cx="9" cy="8" r="3.25" />
      <path d="M20.5 20.5v-1.6a3.5 3.5 0 0 0-2.6-3.35" />
      <path d="M16.1 4.65a3.25 3.25 0 0 1 0 6.35" />
    </template>

    <template v-else-if="name === 'book' || name === 'playbook'">
      <path d="M5 19.25A2.25 2.25 0 0 1 7.25 17H19.5" />
      <path d="M7.25 3.5H19.5v15.5H7.25A2.25 2.25 0 0 1 5 16.75v-11A2.25 2.25 0 0 1 7.25 3.5Z" />
    </template>

    <!-- legacy unused; keep harmless fallbacks -->
    <template v-else-if="name === 'bot'">
      <path d="M12 5v3" />
      <rect x="6" y="8" width="12" height="10" rx="2.5" />
      <path d="M9.5 13h.01M14.5 13h.01M10 16h4" />
    </template>

    <template v-else-if="name === 'hook'">
      <path d="M9 4h4" />
      <path d="M11 4v8.5a3.5 3.5 0 1 0 3.5 3.5" />
    </template>

    <template v-else-if="name === 'plug'">
      <path d="M9 5v5M15 5v5" />
      <path d="M7 10h10" />
      <path d="M8 10v1.5a4 4 0 0 0 8 0V10" />
      <path d="M12 15.5V19" />
    </template>
  </svg>
</template>
