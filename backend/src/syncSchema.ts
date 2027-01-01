/**
 * Creates any missing tables:       npm run db:sync
 * Also updates existing columns:    npm run db:sync -- --alter
 *
 * Uses the direct Neon connection, because schema changes don't belong on the pooler.
 */
import './config';

if (process.env.DATABASE_URL_UNPOOLED) {
  process.env.DATABASE_URL = process.env.DATABASE_URL_UNPOOLED;
}

const syncSchema = async (): Promise<void> => {
  // Loaded here so that they connect with the URL chosen above.
  const { sequelize } = await import('./database');
  const { associate } = await import('./models');
  try {
    associate();
    await sequelize.sync({ alter: process.argv.includes('--alter') });
    console.log(`Schema is up to date: ${Object.keys(sequelize.models).join(', ')}`);
  } finally {
    await sequelize.close();
  }
};

syncSchema().catch((error) => {
  console.error('Schema sync failed:', error);
  process.exit(1); // a half-open connection would otherwise keep this running
});
