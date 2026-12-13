export const formatDate = (value: string) => new Intl.DateTimeFormat('sw-TZ', { dateStyle: 'medium' }).format(new Date(value))
export const initials = (name?: string | null) => (name || 'U').trim().split(/\s+/).slice(0, 2).map((part) => part[0]?.toUpperCase()).join('')
