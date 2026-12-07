<script setup lang="ts">
// System admin lists use vxe-table; factor wide-grid columns land in a later phase.
const rows = [
  { symbol: 'rb2501', factor: 'mom_20', value: 0 },
  { symbol: 'i2501', factor: 'mom_20', value: 0 },
]
</script>

<template>
  <table class="stub-grid">
    <thead>
      <tr>
        <th>symbol</th>
        <th>factor</th>
        <th>value</th>
      </tr>
    </thead>
    <tbody>
      <tr v-for="row in rows" :key="`${row.symbol}-${row.factor}`">
        <td>{{ row.symbol }}</td>
        <td>{{ row.factor }}</td>
        <td>{{ row.value }}</td>
      </tr>
    </tbody>
  </table>
</template>

<style scoped>
.stub-grid {
  width: 100%;
  border-collapse: collapse;
  font-size: 0.92rem;
}
.stub-grid th,
.stub-grid td {
  border-bottom: 1px solid var(--line);
  text-align: left;
  padding: 0.45rem 0.35rem;
}
.stub-grid th {
  color: var(--muted);
  font-weight: 500;
}
</style>
