/**
 * Email verification stub — structure ready for real mail API later.
 * Replace bodies with POST /api/auth/send-code, /verify-code, /register, /reset-password.
 */

export type MailPurpose = "register" | "reset";

const CODE_KEY = "mystabx-auth-mail-codes";

type CodeStore = Record<string, { code: string; purpose: MailPurpose; exp: number }>;

function readStore(): CodeStore {
  try {
    return JSON.parse(localStorage.getItem(CODE_KEY) || "{}") as CodeStore;
  } catch {
    return {};
  }
}

function writeStore(s: CodeStore) {
  try {
    localStorage.setItem(CODE_KEY, JSON.stringify(s));
  } catch {
    /* ignore */
  }
}

function key(email: string, purpose: MailPurpose) {
  return `${purpose}:${email.trim().toLowerCase()}`;
}

/** Stub: generate & store a 6-digit code (shown in UI note; real mail would send). */
export async function sendVerificationCode(
  email: string,
  purpose: MailPurpose,
): Promise<{ ok: boolean; message: string; codeForDev?: string }> {
  const trimmed = email.trim().toLowerCase();
  if (!trimmed.includes("@")) {
    return { ok: false, message: "请输入有效邮箱" };
  }
  // Simulate network
  await new Promise((r) => setTimeout(r, 280));
  const code = String(Math.floor(100000 + Math.random() * 900000));
  const store = readStore();
  store[key(trimmed, purpose)] = {
    code,
    purpose,
    exp: Date.now() + 10 * 60 * 1000,
  };
  writeStore(store);
  return {
    ok: true,
    message: "验证码已发送（stub，未真实发信）",
    codeForDev: code,
  };
}

export async function verifyCode(
  email: string,
  purpose: MailPurpose,
  code: string,
): Promise<{ ok: boolean; message: string }> {
  const trimmed = email.trim().toLowerCase();
  const entered = code.trim();
  if (!entered) return { ok: false, message: "请输入验证码" };
  await new Promise((r) => setTimeout(r, 120));
  const row = readStore()[key(trimmed, purpose)];
  if (!row || row.exp < Date.now()) {
    return { ok: false, message: "验证码无效或已过期，请重新获取" };
  }
  if (row.code !== entered) {
    return { ok: false, message: "验证码不正确" };
  }
  return { ok: true, message: "验证通过" };
}

export function clearCode(email: string, purpose: MailPurpose) {
  const store = readStore();
  delete store[key(email, purpose)];
  writeStore(store);
}
