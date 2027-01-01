import { Channel } from 'amqplib';
import { Logger } from 'winston';
import { winstonLogger } from '../shared/logger';
import { processTeamScores } from '../utils/processTeamScores';
import { EXCHANGE, SCORES_QUEUE, SCORES_ROUTING_KEY } from './names';

const log: Logger = winstonLogger('queueSubscriber', 'debug');

export const subscribeMessages = async (channel: Channel): Promise<void> => {
  await channel.assertExchange(EXCHANGE, 'direct');
  await channel.assertQueue(SCORES_QUEUE, { durable: true, autoDelete: false });
  await channel.bindQueue(SCORES_QUEUE, EXCHANGE, SCORES_ROUTING_KEY);

  await channel.consume(SCORES_QUEUE, async (msg) => {
    if (!msg) return; // the broker cancelled this consumer
    try {
      const { matchId } = JSON.parse(msg.content.toString());
      log.info(`Payload received in ${SCORES_QUEUE} : ${matchId}`);
      await processTeamScores(matchId);
    } catch (error) {
      log.log('error', `Could not process message from ${SCORES_QUEUE}:`, error);
    }
    channel.ack(msg);
  });
};
