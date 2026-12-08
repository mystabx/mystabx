/** Avatar / label helpers for signed-in user chrome. */

const HAN = /\p{Script=Han}/u;
const LATIN_START = /^[A-Za-z]/;

/**
 * Avatar text:
 * - English-leading name → first word’s initial (uppercased)
 * - Otherwise → last two Han characters (or last two chars / single char fallback)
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
  if (han.length === 1) return han[0];

  const chars = [...n];
  if (chars.length >= 2) return chars.slice(-2).join("");
  return chars[0]!.toUpperCase();
}
