/** Open 量化平台演示（后台）home in a new browser tab; portal tab stays. */
export function openBackendHomeTab() {
  if (typeof window === "undefined") return;
  const url = `${window.location.origin}${window.location.pathname}#/backend/home`;
  window.open(url, "_blank", "noopener,noreferrer");
}
