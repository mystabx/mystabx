<script setup lang="ts">
import { RouterLink, RouterView } from 'vue-router'
</script>

<template>
  <div class="shell">
    <header class="top">
      <div class="brand">mystabx</div>
      <nav>
        <RouterLink to="/">工作台</RouterLink>
        <RouterLink to="/market">行情</RouterLink>
        <RouterLink to="/research">研究</RouterLink>
        <RouterLink to="/risk">风控</RouterLink>
      </nav>
    </header>
    <main>
      <RouterView />
    </main>
  </div>
</template>
