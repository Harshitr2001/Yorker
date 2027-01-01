import client, { Channel } from 'amqplib';
import { Logger } from 'winston';
import { config } from '../config';
import { winstonLogger } from '../shared/logger';

const log: Logger = winstonLogger('queueConnection', 'debug');

/** Opens a channel. `onClose` runs if the connection is lost afterwards. */
export const createConnection = async (onClose: () => void): Promise<Channel> => {
  const connection = await client.connect(config.RABBITMQ_ENDPOINT!);
  // Without a listener, a dropped connection would crash the process.
  connection.on('error', (error) => log.log('error', 'RabbitMQ connection error:', error));
  connection.on('close', onClose);
  const channel = await connection.createChannel();
  log.info('Connected to queue successfully');
  return channel;
};
