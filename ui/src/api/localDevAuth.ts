/** Local/dev-only Auth prefill. Never active in production builds. */

export type LocalDevAuthPrefill = {
  email: string;
  password: string;
};

/**
 * Returns prefill credentials only when `import.meta.env.DEV` is true
 * and Vite development env vars are set (e.g. `.env.development.local`).
 * Production builds replace DEV with false; dead-code elimination drops this path.
 */
export function getLocalDevAuthPrefill(): LocalDevAuthPrefill | null {
  if (!import.meta.env.DEV) return null;
  const email = String(import.meta.env.VITE_LOCAL_TEST_EMAIL ?? "").trim();
  const password = String(import.meta.env.VITE_LOCAL_TEST_PASSWORD ?? "");
  if (!email || !email.includes("@")) return null;
  return { email, password };
}

/** True when email matches the local DEV test account (password optional check). */
export function isLocalDevTestEmail(email: string): boolean {
  const prefill = getLocalDevAuthPrefill();
  if (!prefill) return false;
  return email.trim().toLowerCase() === prefill.email.toLowerCase();
}

/**
 * In DEV, if a local test password is configured and email matches,
 * require that password. Otherwise leave stub behavior (any password).
 */
export function acceptsLocalDevSignIn(email: string, password: string): boolean | null {
  const prefill = getLocalDevAuthPrefill();
  if (!prefill) return null;
  if (!isLocalDevTestEmail(email)) return null;
  if (!prefill.password) return true;
  return password === prefill.password;
}
