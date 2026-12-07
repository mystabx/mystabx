/** User mode dictionary: storage code → display label (个人 / 机构). */
export type UserModeCode = 'solo' | 'institution'

export const USER_MODE_DICT: ReadonlyArray<{ value: UserModeCode; label: string }> = [
  { value: 'solo', label: '个人' },
  { value: 'institution', label: '机构' },
]

const LABEL_BY_CODE: Record<UserModeCode, string> = {
  solo: '个人',
  institution: '机构',
}

export function userModeLabel(code: string | null | undefined): string {
  if (code === 'solo' || code === 'institution') return LABEL_BY_CODE[code]
  return code || '—'
}

export function userModeTagClass(code: string | null | undefined): string {
  if (code === 'solo') return 'tag-accent'
  if (code === 'institution') return 'tag-blue'
  return 'tag-gray'
}
