<script setup lang="ts">
defineProps<{ name: string }>();
</script>

<template>
  <!--
    Minimal 24×24 stroke set for the left nav.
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

    <template v-else-if="name === 'server'">
      <rect x="3.5" y="3.5" width="17" height="7" rx="1.5" />
      <rect x="3.5" y="13.5" width="17" height="7" rx="1.5" />
      <path d="M7 7h2M7 17h2" />
    </template>

    <template v-else-if="name === 'spark'">
      <path d="M12 3.5 13.4 9.1 19 10.5 13.4 11.9 12 17.5 10.6 11.9 5 10.5 10.6 9.1Z" />
    </template>

    <template v-else-if="name === 'bot'">
      <path d="M12 5v3" />
      <rect x="6" y="8" width="12" height="10" rx="2.5" />
      <path d="M9.5 13h.01M14.5 13h.01M10 16h4" />
    </template>

    <template v-else-if="name === 'slash'">
      <path d="M5 7l6 5-6 5" />
      <path d="M12 17h7" />
    </template>

    <template v-else-if="name === 'hook'">
      <path d="M9 4h4" />
      <path d="M11 4v8.5a3.5 3.5 0 1 0 3.5 3.5" />
    </template>

    <template v-else-if="name === 'gear'">
      <path d="M5 8h8M17 8h2" />
      <path d="M5 16h2M11 16h8" />
      <circle cx="15.5" cy="8" r="2" />
      <circle cx="8.5" cy="16" r="2" />
    </template>

    <template v-else-if="name === 'plug'">
      <path d="M9 5v5M15 5v5" />
      <path d="M7 10h10" />
      <path d="M8 10v1.5a4 4 0 0 0 8 0V10" />
      <path d="M12 15.5V19" />
    </template>

    <template v-else-if="name === 'lib'">
      <path d="M5 5h2.5v14H5z" />
      <path d="M10 5h2.5v14H10z" />
      <path d="M15 7h2.5v12H15z" />
    </template>

    <template v-else-if="name === 'broker'">
      <path d="M3.5 20.5h17" />
      <path d="M5.5 20.5V10l6.5-5.5L18.5 10v10.5" />
      <path d="M10 20.5v-4.5h4v4.5" />
      <path d="M9 12.5h.01M12 12.5h.01M15 12.5h.01" />
    </template>

    <template v-else-if="name === 'stack'">
      <path d="M12 3.5 4.5 7.5 12 11.5 19.5 7.5Z" />
      <path d="M4.5 12.25 12 16.25 19.5 12.25" />
      <path d="M4.5 16.75 12 20.75 19.5 16.75" />
    </template>

    <template v-else-if="name === 'learn'">
      <path d="M12 6.25c-2.2-1.4-5.2-1.9-8-1.4v11.8c2.8-.5 5.8 0 8 1.4 2.2-1.4 5.2-1.9 8-1.4V4.85c-2.8-.5-5.8 0-8 1.4Z" />
      <path d="M12 6.25v11.8" />
    </template>

    <template v-else-if="name === 'users'">
      <path d="M15.5 20.5v-1.7a3.5 3.5 0 0 0-3.5-3.5H6.5a3.5 3.5 0 0 0-3.5 3.5v1.7" />
      <circle cx="9" cy="8" r="3.25" />
      <path d="M20.5 20.5v-1.6a3.5 3.5 0 0 0-2.6-3.35" />
      <path d="M16.1 4.65a3.25 3.25 0 0 1 0 6.35" />
    </template>

    <template v-else-if="name === 'book'">
      <path d="M5 19.25A2.25 2.25 0 0 1 7.25 17H19.5" />
      <path d="M7.25 3.5H19.5v15.5H7.25A2.25 2.25 0 0 1 5 16.75v-11A2.25 2.25 0 0 1 7.25 3.5Z" />
    </template>
  </svg>
</template>
