<template>
  <div class="page">
    <main class="content">
      <div class="backend-pane">
        <div class="stub-surface" aria-hidden="true"></div>
      </div>
    </main>
  </div>
</template>

<style scoped>
.stub-surface {
  flex: 1 1 auto;
  min-height: 0;
  width: 100%;
  border: 1px solid color-mix(in srgb, var(--rule) 90%, transparent);
  border-radius: var(--r-sm);
  background: var(--sunken);
}
</style>
