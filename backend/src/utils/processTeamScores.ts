import { Transaction } from 'sequelize';
import { Logger } from 'winston';
import { sequelize } from '../database';
import { MatchModel } from '../models/match';
import { UserTeamModel, UserTeamPlayerModel } from '../models/userTeam';
import { cacheKeys, invalidate } from '../redis/cache';
import { winstonLogger } from '../shared/logger';
import { basePoints, CAPTAIN_MULTIPLIER, rankByPoints, VICE_CAPTAIN_MULTIPLIER } from './scoring';

const log: Logger = winstonLogger('processTeamScores', 'debug');

/** Scores one player's performance in every fantasy team that picked them. */
const scorePlayer = async (playerStats: any, userTeamIds: string[], transaction: Transaction): Promise<void> => {
  const { playerId } = playerStats;
  const runs = Number(playerStats.runs);
  const wickets = Number(playerStats.wickets);

  if (!playerId || !Number.isFinite(runs) || !Number.isFinite(wickets)) {
    throw new Error(`Invalid data for player: ${JSON.stringify(playerStats)}`);
  }

  const base = basePoints(runs, wickets);
  const roles = [
    { isCaptain: true, isViceCaptain: false, points: base * CAPTAIN_MULTIPLIER },
    { isCaptain: false, isViceCaptain: true, points: base * VICE_CAPTAIN_MULTIPLIER },
    { isCaptain: false, isViceCaptain: false, points: base },
  ];

  for (const { isCaptain, isViceCaptain, points } of roles) {
    await UserTeamPlayerModel.update(
      { runs, wickets, points },
      { where: { playerId, userTeamId: userTeamIds, isCaptain, isViceCaptain }, transaction }
    );
  }
};

const processTeamScores = async (matchId: string): Promise<void> => {
  const match = await MatchModel.findByPk(matchId);
  const scoreBoard = match?.dataValues.scoreboard;

  if (!match || !scoreBoard || !scoreBoard.length) {
    return;
  }

  try {
    await sequelize.transaction(
      { isolationLevel: Transaction.ISOLATION_LEVELS.REPEATABLE_READ },
      async (transaction) => {
        const userTeams = await UserTeamModel.findAll({ where: { matchId }, transaction });
        const userTeamIds = userTeams.map((team) => team.dataValues.id);

        for (const playerStats of scoreBoard) {
          await scorePlayer(playerStats, userTeamIds, transaction);
        }

        const totals: Array<{ id: string; points: number }> = [];
        for (const id of userTeamIds) {
          const points = await UserTeamPlayerModel.sum('points', { where: { userTeamId: id }, transaction });
          totals.push({ id, points: points || 0 });
        }

        for (const { id, points, rank } of rankByPoints(totals)) {
          await UserTeamModel.update(
            { pointsObtained: points, leaderBoardRank: rank, isScoredComputed: true },
            { where: { id }, transaction }
          );
        }

        await match.update({ isCompleted: true, status: 'completed' }, { transaction });
        log.info(`Scored ${userTeamIds.length} teams for match ${matchId}`);
      }
    );
  } catch (error) {
    log.log('error', `Error in processing team scores for match ${matchId}:`, error);
    return;
  }

  await invalidate(cacheKeys.matches(match.dataValues.tournamentId), cacheKeys.matchPlayers(matchId));
};

export { processTeamScores };
