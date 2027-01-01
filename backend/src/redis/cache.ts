import { Logger } from 'winston';
import { winstonLogger } from '../shared/logger';
import { client } from './redis.connection';

const log: Logger = winstonLogger('cache', 'debug');
const DEFAULT_TTL_SECONDS = 3600;

export const cacheKeys = {
  tournaments: (): string => 'tournaments:all',
  matches: (tournamentId: string): string => `matches:tournament:${tournamentId}`,
  matchPlayers: (matchId: string): string => `matches:players:${matchId}`,
};

/**
 * Returns the cached value for `key`, or loads and caches it. The cache is an
 * optimisation only: when Redis is down, requests are served by `load`.
 * A null result is returned but never cached.
 */
export const getOrLoad = async <T>(key: string, load: () => Promise<T>, ttlSeconds = DEFAULT_TTL_SECONDS): Promise<T> => {
  if (client.isReady) {
    try {
      const cached = await client.get(key);
      if (cached) return JSON.parse(cached) as T;
    } catch (error) {
      log.log('error', `Cache read failed for ${key}:`, error);
    }
  }

  const value = await load();

  if (value !== null && client.isReady) {
    client.setEx(key, ttlSeconds, JSON.stringify(value)).catch((error) => {
      log.log('error', `Cache write failed for ${key}:`, error);
    });
  }
  return value;
};

export const invalidate = async (...keys: string[]): Promise<void> => {
  if (!client.isReady) return;
  try {
    await client.del(keys);
  } catch (error) {
    log.log('error', `Cache invalidation failed for ${keys.join(', ')}:`, error);
  }
};
