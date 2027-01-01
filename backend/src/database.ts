import './config'; // loads .env before the connection settings are read
import { Logger } from 'winston';
import { Options, Sequelize } from 'sequelize';
import { winstonLogger } from './shared/logger';

const log: Logger = winstonLogger('database', 'debug');

/** Set when the database is hosted (Neon); otherwise the local PG_* settings apply. */
const databaseUrl = process.env.DATABASE_URL;

const hostedOptions = (connectionString: string): Options => {
  const url = new URL(connectionString);
  return {
    host: url.hostname,
    port: parseInt(url.port || '5432', 10),
    username: decodeURIComponent(url.username),
    password: decodeURIComponent(url.password),
    database: url.pathname.slice(1),
    dialectOptions: { ssl: { rejectUnauthorized: true }, clientMinMessages: 'ignore' },
    // Neon's pooler shares sessions between clients, so don't SET anything on them.
    keepDefaultTimezone: true,
    standardConformingStrings: false,
  } as Options;
};

const localOptions = (): Options => ({
  host: process.env.PG_HOST || 'localhost',
  port: parseInt(process.env.PG_PORT || '5432', 10),
  username: process.env.PG_USER || 'postgres',
  password: process.env.PG_PASSWORD || '',
  database: process.env.PG_DATABASE || 'yorker_2',
});

export const sequelize = new Sequelize({
  dialect: 'postgres',
  logging: false,
  ...(databaseUrl ? hostedOptions(databaseUrl) : localOptions()),
});

export async function databaseConnection(): Promise<void> {
  try {
    await sequelize.authenticate();
    // A hosted schema only changes through `npm run db:sync`, never on startup.
    if (!databaseUrl) {
      await sequelize.sync({ alter: true });
    }
    log.info(`Connected to PostgreSQL (${databaseUrl ? 'hosted' : 'local'}).`);
  } catch (error) {
    log.error('Server Unable to connect to the database.');
    log.log('error', 'databaseConnection() method error:', error);
  }
}
