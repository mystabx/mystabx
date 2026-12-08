/** Avatar / label helpers for signed-in user chrome. */

const HAN = /\p{Script=Han}/u;
const LATIN_START = /^[A-Za-z]/;
/** Ignore spaces / common punctuation when picking CJK digrams. */
const SKIP = /[\s·・．。.，,、\-_/|\\'"`~!@#$%^&*()+=\[\]{}<>?:;]/;

/**
 * Avatar text:
 * - English-leading name → first word’s initial (uppercased)
 * - Otherwise → last two Han characters (or last two significant chars / single char)
 * Keep digrams short so circular fallbacks stay on one horizontal line.
 */
export function userAvatarLabel(displayName: string | null | undefined): string {
  const n = (displayName || "").trim();
  if (!n) return "?";

  const firstWord = n.split(/\s+/)[0] || n;
  if (LATIN_START.test(firstWord)) {
    return firstWord.charAt(0).toUpperCase();
  }

  const han = [...n].filter((ch) => HAN.test(ch));
  if (han.length >= 2) return han.slice(-2).join("");
  if (han.length === 1) return han[0]!;

  const chars = [...n].filter((ch) => !SKIP.test(ch));
  if (chars.length >= 2) return chars.slice(-2).join("");
  if (chars.length === 1) return chars[0]!.toUpperCase();
  return "?";
}
