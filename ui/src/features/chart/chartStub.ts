/**
 * Lightweight Charts wrapper placeholder.
 * Charts should own their buffers — do not create a Vue VNode per point (§12.4).
 */
export function createChartHost(_el: HTMLElement): { dispose: () => void } {
  return {
    dispose() {
      /* no-op skeleton */
    },
  }
}
