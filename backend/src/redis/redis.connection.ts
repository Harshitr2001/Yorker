import { createClient } from 'redis';
import { config } from '../config';
import { winstonLogger } from '../shared/logger';
import { Logger } from 'winston';

type RedisClient = ReturnType<typeof createClient>;
const log: Logger = winstonLogger('redisConnection', 'debug');
const client: RedisClient = createClient({ url: `${config.REDIS_HOST}` });

// Without a listener, a dropped Redis connection would crash the process.
client.on('error', (error: unknown) => {
  log.log('error', 'Redis error:', error);
});

const redisConnect = async (): Promise<void> => {
  try {
    await client.connect();
    log.info(`Redis Connection: ${await client.ping()}`);
  } catch (error) {
    log.log('error', 'redisConnect() method error:', error);
  }
};

export { redisConnect, client };
