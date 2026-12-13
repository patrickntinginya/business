import { describe, expect, it } from 'vitest'
import { initials, formatDate } from './format'

describe('format helpers', () => {
  it('creates initials from first and last names', () => expect(initials('Asha Mussa')).toBe('AM'))
  it('handles empty names', () => expect(initials('')).toBe('U'))
  it('formats valid dates in Tanzanian locale', () => expect(formatDate('2026-12-12T10:00:00.000Z')).toContain('2026'))
})
