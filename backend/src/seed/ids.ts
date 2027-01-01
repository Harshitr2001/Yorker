import { createHash } from 'crypto';

/** Stable UUID for a natural key, so re-seeding updates instead of duplicating. */
export const idFor = (...key: string[]): string => {
  const h = createHash('sha1').update(['yorker-seed', ...key].join('|')).digest('hex');
  const variant = ((parseInt(h[16], 16) & 0x3) | 0x8).toString(16);
  return `${h.slice(0, 8)}-${h.slice(8, 12)}-5${h.slice(13, 16)}-${variant}${h.slice(17, 20)}-${h.slice(20, 32)}`;
};
