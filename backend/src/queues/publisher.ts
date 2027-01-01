import { Channel } from 'amqplib';
import { Logger } from 'winston';
import { config } from '../config';
import { winstonLogger } from '../shared/logger';
import { processTeamScores } from '../utils/processTeamScores';
import { EXCHANGE, SCORES_ROUTING_KEY } from './names';

const log: Logger = winstonLogger('queuePublisher', 'debug');

/**
 * Queues a match for scoring, or scores it right away when RabbitMQ is not
 * configured. Throws if the match could not be queued, so callers can report it.
 */
export const requestScoring = async (channel: Channel | undefined, matchId: string): Promise<void> => {
  if (!config.RABBITMQ_ENDPOINT) {
    await processTeamScores(matchId);
    return;
  }
  if (!channel) throw new Error('RabbitMQ is not connected');

  await channel.assertExchange(EXCHANGE, 'direct');
  channel.publish(EXCHANGE, SCORES_ROUTING_KEY, Buffer.from(JSON.stringify({ matchId })), { persistent: true });
  log.info(`Queued match ${matchId} for scoring`);
};
