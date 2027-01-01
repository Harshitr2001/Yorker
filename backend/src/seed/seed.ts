/**
 * Seeds IPL 2027: the tournament, 10 teams, their squads and a sample fixture list.
 *
 *   npm run seed
 *
 * Safe to re-run: ids are derived from names, so rows are updated in place and
 * users, their fantasy teams and submitted scores are kept.
 *
 * Squads, roles and photos in ipl2027.json are real. The fixtures are NOT: the
 * official schedule was unpublished in December 2026, so this generates a single
 * round robin inside the announced window (27 March - 30 May 2027).
 */
import '../config'; // loads .env before the database module reads it
import { sequelize } from '../database';
import { associate } from '../models';
import { MatchModel } from '../models/match';
import { PlayerModel } from '../models/player';
import { TeamModel } from '../models/team';
import { TournamentModel } from '../models/tournament';
import { client } from '../redis/redis.connection';
import { idFor } from './ids';
import data from './ipl2027.json';

type Role = 'batsman' | 'bowler' | 'allrounder' | 'wicketkeeper';

const DAY_MS = 24 * 60 * 60 * 1000;
const FIRST_MATCH = new Date('2027-03-27T19:30:00+05:30');

/** The app requires a photo URL, so players without one get an initials avatar. */
const avatarFor = (name: string): string =>
  `https://ui-avatars.com/api/?size=256&format=png&background=1de9b6&color=000&name=${encodeURIComponent(name)}`;

/** Circle method: every team plays every other once, five matches per round. */
const roundRobin = <T>(teams: T[]): Array<[T, T]> => {
  const [fixed, ...rest] = teams;
  const pairs: Array<[T, T]> = [];
  for (let round = 0; round < teams.length - 1; round++) {
    const order = [fixed, ...rest.slice(round), ...rest.slice(0, round)];
    for (let i = 0; i < order.length / 2; i++) {
      const a = order[i];
      const b = order[order.length - 1 - i];
      // Alternate who hosts; the fixed team would otherwise always be at home.
      pairs.push((i === 0 ? round : i) % 2 === 0 ? [a, b] : [b, a]);
    }
  }
  return pairs;
};

const clearCache = async (tournamentId: string, matchIds: string[]): Promise<void> => {
  try {
    await client.connect();
    await client.del([
      'tournaments:all',
      `matches:tournament:${tournamentId}`,
      ...matchIds.map((id) => `matches:players:${id}`),
    ]);
  } catch (error) {
    console.warn('Could not clear the Redis cache; old data may show for up to an hour.', error);
  } finally {
    if (client.isOpen) await client.quit();
  }
};

const seed = async (): Promise<void> => {
  associate();
  await sequelize.sync();

  const tournamentId = idFor(data.tournament.name);
  const teams = data.teams.map((team) => {
    const teamId = idFor('team', team.name);
    return {
      id: teamId,
      name: team.name,
      logo: team.logo,
      venue: team.venue,
      squad: team.players.map((player) => ({
        id: idFor('player', team.name, player.name),
        name: player.name,
        teamId,
        role: player.role as Role,
        credits: player.credits,
        photo: player.photo ?? avatarFor(player.name),
      })),
    };
  });

  const matches = roundRobin(teams).map(([home, away], index) => ({
    id: idFor('match', data.tournament.name, String(index + 1)),
    name: `${home.name} vs ${away.name}`,
    teamAId: home.id,
    teamBId: away.id,
    date: new Date(FIRST_MATCH.getTime() + index * DAY_MS),
    status: 'scheduled' as const,
    venue: home.venue,
    tournamentId,
  }));

  await sequelize.transaction(async (transaction) => {
    await TournamentModel.bulkCreate(
      [{
        id: tournamentId,
        name: data.tournament.name,
        startDate: new Date(data.tournament.startDate),
        endDate: new Date(data.tournament.endDate),
        tournamentLogo: data.tournament.logo,
        status: 'upcoming',
        isActive: true,
      }],
      { transaction, updateOnDuplicate: ['name', 'startDate', 'endDate', 'tournamentLogo'] }
    );
    await TeamModel.bulkCreate(
      teams.map(({ id, name, logo, squad }) => ({ id, name, logo, players: squad.map((p) => p.id) })),
      { transaction, updateOnDuplicate: ['name', 'logo', 'players'] }
    );
    await PlayerModel.bulkCreate(
      teams.flatMap((team) => team.squad),
      { transaction, updateOnDuplicate: ['name', 'teamId', 'role', 'credits', 'photo'] }
    );
    // status is left out so that completed matches stay completed on a re-run.
    await MatchModel.bulkCreate(matches, {
      transaction,
      updateOnDuplicate: ['name', 'teamAId', 'teamBId', 'date', 'venue'],
    });
  });

  await clearCache(tournamentId, matches.map((match) => match.id));

  const playerCount = teams.reduce((total, team) => total + team.squad.length, 0);
  console.log(
    `Seeded ${data.tournament.name}: ${teams.length} teams, ${playerCount} players, ${matches.length} matches.`
  );
};

seed()
  .catch((error) => {
    console.error('Seeding failed:', error);
    process.exitCode = 1;
  })
  .finally(() => sequelize.close());
