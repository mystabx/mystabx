<template>
  <div class="page">
    <main class="content backend-stub">
      <div class="bh-pane">
        <div class="bh-surface" aria-hidden="true"></div>
      </div>
    </main>
  </div>
</template>

<style scoped>
.backend-stub {
  flex: 1;
  min-height: 0;
  width: 100%;
}

.bh-pane {
  box-sizing: border-box;
  width: 100%;
  min-height: 100%;
  flex: 1;
  display: flex;
  flex-direction: column;
  padding: 16px var(--gutter) 20px;
}

.bh-surface {
  flex: 1 1 auto;
  min-height: 180px;
  width: 100%;
  border: 1px dashed color-mix(in srgb, var(--rule) 85%, transparent);
  border-radius: calc(var(--r-md) + 2px);
  background: color-mix(in srgb, var(--sunken) 70%, var(--surface));
}
</style>
