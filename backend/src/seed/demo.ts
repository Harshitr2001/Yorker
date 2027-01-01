/**
 * Adds finished demo matches, so the Completed tab, leaderboards and team
 * results have something to show before the tournament starts.
 *
 *   npm run seed && npm run seed:demo
 *
 * The scores are invented, which is why every match is named "Demo match".
 * The demo users get random passwords, so nobody can log in as them.
 * Safe to re-run: ids and scores are derived from names.
 */
import '../config';
import { createHash, randomBytes } from 'crypto';
import { hash } from 'bcryptjs';
import { Op } from 'sequelize';
import { sequelize } from '../database';
import { associate } from '../models';
import { MatchModel } from '../models/match';
import { PlayerModel } from '../models/player';
import { UserModel } from '../models/user';
import { UserTeamModel, UserTeamPlayerModel } from '../models/userTeam';
import { client, redisConnect } from '../redis/redis.connection';
import { processTeamScores } from '../utils/processTeamScores';
import { findTeamError, TEAM_SIZE } from '../utils/teamRules';
import { idFor } from './ids';
import data from './ipl2027.json';

const DEMO_MATCHES = [
  { home: 'Mumbai Indians', away: 'Chennai Super Kings', date: '2026-12-19T19:30:00+05:30' },
  { home: 'Royal Challengers Bengaluru', away: 'Kolkata Knight Riders', date: '2026-12-22T19:30:00+05:30' },
  { home: 'Gujarat Titans', away: 'Rajasthan Royals', date: '2026-12-26T19:30:00+05:30' },
];
const DEMO_USERS = ['demo_cover_drive', 'demo_googly', 'demo_helicopter', 'demo_third_man', 'demo_silly_point', 'demo_reverse_swing'];

interface SquadPlayer {
  id: string;
  teamId: string;
  role: string;
  credits: number;
}

/** A repeatable number in [0, 1) for a natural key. */
const randomFor = (...key: string[]): number =>
  createHash('sha1').update(key.join('|')).digest().readUInt32BE(0) / 2 ** 32;

const shuffle = <T extends { id: string }>(items: T[], ...key: string[]): T[] =>
  [...items].sort((a, b) => randomFor(...key, a.id) - randomFor(...key, b.id));

const scoreFor = (player: SquadPlayer, matchId: string) => {
  const isBowler = player.role === 'bowler';
  const canBowl = isBowler || player.role === 'allrounder';
  return {
    playerId: player.id,
    runs: Math.floor(randomFor('runs', matchId, player.id) ** 2 * (isBowler ? 20 : 85)),
    wickets: canBowl ? Math.floor(randomFor('wickets', matchId, player.id) ** 2 * 5) : 0,
  };
};

/** Shuffles until the first eleven players follow the same rules as the app. */
const pickTeam = (players: SquadPlayer[], teamAId: string, teamBId: string, username: string, matchId: string): SquadPlayer[] => {
  for (let attempt = 0; attempt < 200; attempt++) {
    const picked = shuffle(players, 'team', username, matchId, String(attempt)).slice(0, TEAM_SIZE);
    const error = findTeamError({
      playerIds: picked.map((player) => player.id),
      captainId: picked[0].id,
      viceCaptainId: picked[1].id,
      players: picked,
      teamAId,
      teamBId,
    });
    if (!error) return picked;
  }
  throw new Error(`No valid team found for ${username}`);
};

const seedMatch = async (index: number, userIds: Map<string, string>): Promise<void> => {
  const { home, away, date } = DEMO_MATCHES[index];
  const matchId = idFor('demo-match', String(index + 1));
  const teamAId = idFor('team', home);
  const teamBId = idFor('team', away);

  const rows = await PlayerModel.findAll({ where: { teamId: { [Op.in]: [teamAId, teamBId] } } });
  const squads = rows.map((row) => row.dataValues as SquadPlayer);
  if (!squads.length) throw new Error('No players found. Run "npm run seed" first.');

  // The eleven most expensive players of each side take the field.
  const playing = [teamAId, teamBId].flatMap((teamId) =>
    shuffle(squads.filter((player) => player.teamId === teamId), 'eleven', matchId)
      .sort((a, b) => b.credits - a.credits)
      .slice(0, TEAM_SIZE)
  );

  await sequelize.transaction(async (transaction) => {
    await MatchModel.bulkCreate(
      [{
        id: matchId,
        name: `Demo match ${index + 1}`,
        teamAId,
        teamBId,
        date: new Date(date),
        status: 'completed',
        isCompleted: true,
        venue: data.teams.find((team) => team.name === home)!.venue,
        tournamentId: idFor(data.tournament.name),
        scoreboard: playing.map((player) => scoreFor(player, matchId)),
      }],
      { transaction, updateOnDuplicate: ['name', 'date', 'venue', 'scoreboard'] }
    );

    for (const [username, userId] of userIds) {
      const userTeamId = idFor('demo-team', username, matchId);
      const picked = pickTeam(playing, teamAId, teamBId, username, matchId);
      await UserTeamModel.bulkCreate([{ id: userTeamId, userId, matchId }], { transaction, ignoreDuplicates: true });
      await UserTeamPlayerModel.bulkCreate(
        picked.map((player, position) => ({
          id: idFor('demo-pick', userTeamId, player.id),
          userTeamId,
          playerId: player.id,
          isCaptain: position === 0,
          isViceCaptain: position === 1,
          points: 0,
        })),
        { transaction, ignoreDuplicates: true }
      );
    }
  });

  // The same code that scores real matches; it also refreshes the cache.
  await processTeamScores(matchId);
};

const seedDemo = async (): Promise<void> => {
  associate();
  await redisConnect();

  const userIds = new Map<string, string>();
  for (const username of DEMO_USERS) {
    const [user] = await UserModel.findOrCreate({
      where: { username },
      defaults: { id: idFor('demo-user', username), username, password: await hash(randomBytes(24).toString('hex'), 10) },
    });
    userIds.set(username, user.get('id') as string);
  }
  for (let index = 0; index < DEMO_MATCHES.length; index++) {
    await seedMatch(index, userIds);
  }
  console.log(`Seeded ${DEMO_MATCHES.length} demo matches with ${DEMO_USERS.length} teams each.`);
};

seedDemo()
  .catch((error) => {
    console.error('Demo seeding failed:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    if (client.isReady) await client.quit();
    await sequelize.close();
  });
