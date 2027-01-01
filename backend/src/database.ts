import './config'; // loads .env before the connection settings are read
import { Logger } from 'winston';
import { Sequelize } from 'sequelize';
import { winstonLogger } from './shared/logger';

const log: Logger = winstonLogger('database', 'debug');

export const sequelize = new Sequelize({
  dialect: 'postgres',
  logging: false,
  host: process.env.PG_HOST || 'localhost',
  port: parseInt(process.env.PG_PORT || '5432', 10),
  username: process.env.PG_USER || 'postgres',
  password: process.env.PG_PASSWORD || '',
  database: process.env.PG_DATABASE || 'yorker_2',
});

export async function databaseConnection(): Promise<void> {
  try {
    await sequelize.authenticate();
    await sequelize.sync({ alter: true });
    log.info('PostgreSQL database connection has been established successfully.');
  } catch (error) {
    log.error('Server Unable to connect to the database.');
    log.log('error', 'databaseConnection() method error:', error);
  }
}
