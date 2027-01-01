import { Transaction } from 'sequelize';
import { Logger } from 'winston';
import { sequelize } from '../database';
import { MatchModel } from '../models/match';
import { cacheKeys, invalidate } from '../redis/cache';
import { winstonLogger } from '../shared/logger';
import { basePoints, CAPTAIN_MULTIPLIER, VICE_CAPTAIN_MULTIPLIER } from './scoring';

const log: Logger = winstonLogger('processTeamScores', 'debug');

interface PlayerScore {
  playerId: string;
  runs: number;
  wickets: number;
  base: number;
}

const toPlayerScore = (playerStats: any): PlayerScore => {
  const { playerId } = playerStats;
  const runs = Number(playerStats.runs);
  const wickets = Number(playerStats.wickets);

  if (!playerId || !Number.isFinite(runs) || !Number.isFinite(wickets)) {
    throw new Error(`Invalid data for player: ${JSON.stringify(playerStats)}`);
  }
  return { playerId, runs, wickets, base: basePoints(runs, wickets) };
};

// Both statements cover the whole match at once. One query per player or team
// would hold the transaction open for a network round trip each.
const SCORE_PLAYERS_SQL = `
  UPDATE user_team_players AS pick
  SET runs = score.runs,
      wickets = score.wickets,
      points = score.base * CASE
        WHEN pick."isCaptain" THEN ${CAPTAIN_MULTIPLIER}
        WHEN pick."isViceCaptain" THEN ${VICE_CAPTAIN_MULTIPLIER}
        ELSE 1
      END,
      "updatedAt" = now()
  FROM jsonb_to_recordset(CAST($scores AS jsonb))
         AS score("playerId" uuid, runs int, wickets int, base float),
       user_teams AS team
  WHERE pick."playerId" = score."playerId"
    AND pick."userTeamId" = team.id
    AND team."matchId" = $matchId`;

// RANK gives equal totals the same rank: 1, 1, 3.
const RANK_TEAMS_SQL = `
  UPDATE user_teams AS team
  SET "pointsObtained" = ranked.total,
      "leaderBoardRank" = ranked.rank,
      "isScoredComputed" = true,
      "updatedAt" = now()
  FROM (
    SELECT team.id,
           COALESCE(SUM(pick.points), 0) AS total,
           RANK() OVER (ORDER BY COALESCE(SUM(pick.points), 0) DESC) AS rank
    FROM user_teams AS team
    LEFT JOIN user_team_players AS pick ON pick."userTeamId" = team.id
    WHERE team."matchId" = $matchId
    GROUP BY team.id
  ) AS ranked
  WHERE team.id = ranked.id`;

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
        const scores = JSON.stringify(scoreBoard.map(toPlayerScore));
        await sequelize.query(SCORE_PLAYERS_SQL, { bind: { scores, matchId }, transaction });
        await sequelize.query(RANK_TEAMS_SQL, { bind: { matchId }, transaction });
        await match.update({ isCompleted: true, status: 'completed' }, { transaction });
        log.info(`Scored the teams of match ${matchId}`);
      }
    );
  } catch (error) {
    log.log('error', `Error in processing team scores for match ${matchId}:`, error);
    return;
  }

  await invalidate(cacheKeys.matches(match.dataValues.tournamentId), cacheKeys.matchPlayers(matchId));
};

export { processTeamScores };
