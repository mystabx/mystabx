/** 顶栏头像字：有汉字取末两字；纯拉丁取首字母大写。 */

const HAN = /[\u3400-\u4DBF\u4E00-\u9FFF\uF900-\uFAFF]/

export function nameAvatarText(name?: string | null): string {
  const raw = name?.trim() ?? ''
  if (!raw) return 'U'
  const hans = raw.match(new RegExp(HAN.source, 'g'))
  if (hans?.length) return hans.slice(-2).join('')
  const letter = raw.match(/[A-Za-z0-9]/)?.[0]
  return (letter || raw[0] || 'U').toUpperCase()
}
