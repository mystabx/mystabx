import { computed, ref, watch, type Ref, type ComputedRef } from 'vue'

export function usePagination<T>(source: Ref<T[]> | ComputedRef<T[]>, defaultSize = 10) {
  const page = ref(1)
  const pageSize = ref(defaultSize)

  const total = computed(() => source.value.length)
  const pageCount = computed(() => Math.max(1, Math.ceil(total.value / pageSize.value) || 1))

  const paged = computed(() => {
    const start = (page.value - 1) * pageSize.value
    return source.value.slice(start, start + pageSize.value)
  })

  function setPage(n: number) {
    page.value = Math.min(Math.max(1, n), pageCount.value)
  }

  function setPageSize(n: number) {
    pageSize.value = n
    page.value = 1
  }

  watch(source, () => {
    if (page.value > pageCount.value) page.value = pageCount.value
  })

  return { page, pageSize, pageCount, total, paged, setPage, setPageSize }
}
