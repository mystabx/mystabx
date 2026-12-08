import { onMounted, ref } from "vue";
import { fetchDocsCounts, type DocsDirCount } from "../api/docs";

const counts = ref<Record<string, number>>({});
const loaded = ref(false);
let inflight: Promise<void> | null = null;

async function refresh() {
  const dirs: DocsDirCount[] = await fetchDocsCounts();
  const next: Record<string, number> = {};
  for (const d of dirs) next[d.slug] = d.count;
  counts.value = next;
  loaded.value = true;
}

export function useDocsCounts() {
  onMounted(() => {
    if (loaded.value) return;
    if (!inflight) inflight = refresh().finally(() => {
      inflight = null;
    });
  });

  function countFor(slug: string, fallback?: number): number | undefined {
    if (slug in counts.value) return counts.value[slug];
    return fallback;
  }

  return { counts, loaded, refresh, countFor };
}
