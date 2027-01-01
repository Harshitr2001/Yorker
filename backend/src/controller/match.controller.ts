import { Request, Response } from 'express';
import { Op, Sequelize } from 'sequelize';
import { MatchModel } from '../models/match';
import { PlayerModel } from '../models/player';
import { UserModel } from '../models/user';
import { UserTeamModel } from '../models/userTeam';
import { TeamModel } from '../models/team';
import { TournamentModel } from '../models/tournament';
import { publishDirectMessage } from '../queues/publisher';
import { serverChannel } from '../server';
import { cacheKeys, getOrLoad } from '../redis/cache';

const TEAM_ATTRIBUTES = ['id', 'name', 'logo'];

export const getMatchesByTournament = async (req: Request, res: Response): Promise<void> => {
  try {
    const { tournamentId } = req.params;
    const matches = await getOrLoad(cacheKeys.matches(tournamentId), () =>
      MatchModel.findAll({
        where: { tournamentId },
        include: [
          { model: TeamModel, as: 'teamA', attributes: TEAM_ATTRIBUTES },
          { model: TeamModel, as: 'teamB', attributes: TEAM_ATTRIBUTES },
          { model: TournamentModel, as: 'tournament', attributes: ['id', 'name', 'tournamentLogo'] },
        ],
        order: [
          [Sequelize.literal(`CASE WHEN "matches"."status" = 'scheduled' THEN 1 ELSE 2 END`), 'ASC'],
          ['date', 'ASC'],
        ],
      })
    );
    res.status(200).json(matches);
  } catch (error) {
    console.error('Error fetching matches:', error);
    res.status(500).json({ error: 'An error occurred while fetching matches' });
  }
};

const loadMatchWithPlayers = async (matchId: string) => {
  const match = (await MatchModel.findOne({
    where: { id: matchId },
    include: [
      { model: TeamModel, as: 'teamA', attributes: TEAM_ATTRIBUTES },
      { model: TeamModel, as: 'teamB', attributes: TEAM_ATTRIBUTES },
      { model: TournamentModel, as: 'tournament', attributes: ['id', 'name'] },
    ],
    raw: true,
    nest: true,
  })) as any;

  if (!match) return null;

  const players = await PlayerModel.findAll({
    where: { teamId: { [Op.or]: [match.teamAId, match.teamBId] } },
    order: [['credits', 'DESC']],
    include: [{ model: TeamModel, as: 'team', attributes: TEAM_ATTRIBUTES }],
  });

  return { ...match, players };
};

export const getPlayersByMatch = async (req: Request, res: Response): Promise<void> => {
  try {
    const { matchId } = req.params;
    const match = await getOrLoad(cacheKeys.matchPlayers(matchId), () => loadMatchWithPlayers(matchId));

    if (!match) {
      res.status(404).json({ error: 'Match with the given ID not found' });
      return;
    }
    res.status(200).json(match);
  } catch (error) {
    console.error('Error fetching players:', error);
    res.status(500).json({ error: 'Internal server error' });
  }
};

export const getMatchLeaderBoard = async (req: Request, res: Response): Promise<void> => {
  try {
    const { matchId } = req.params;

    const match = await MatchModel.findByPk(matchId, { attributes: ['id'] });
    if (!match) {
      res.status(404).json({ error: 'Match with the given ID not found' });
      return;
    }

    const userTeams = await UserTeamModel.findAll({
      where: { matchId },
      include: [{ model: UserModel, as: 'user', attributes: ['username'] }],
    });

    const leaderboard = userTeams.map((team) => ({
      teamId: team.dataValues.id,
      userName: (team.get('user') as any)?.username,
      totalPoints: team.dataValues.pointsObtained ?? 0,
    }));
    leaderboard.sort((a, b) => b.totalPoints - a.totalPoints);

    res.status(200).json(leaderboard);
  } catch (error) {
    console.error('Error fetching leaderboard:', error);
    res.status(500).json({ error: 'An error occurred while fetching the leaderboard' });
  }
};

export const submitMatchScores = async (req: Request, res: Response): Promise<void> => {
  try {
    const { matchId } = req.params;
    const { scoreBoard, matchWonBy, wonByEntity, wonByQuantity, isCalledOff, isTie, tossWonBy } = req.body;

    if (!Array.isArray(scoreBoard)) {
      res.status(400).json({ error: 'Invalid or missing scoreBoard data' });
      return;
    }

    const match = await MatchModel.findByPk(matchId);
    if (!match) {
      res.status(404).json({ error: 'Match not found' });
      return;
    }

    await match.update({
      scoreboard: scoreBoard,
      matchWonById: matchWonBy,
      wonByEntity,
      wonByQuantity,
      isCalledOff,
      isTie,
      tossWonById: tossWonBy,
    });

    await publishDirectMessage(
      serverChannel,
      'yorker-app',
      'process-match-scores',
      JSON.stringify({ matchId }),
      'Matches scores are published'
    );

    res.status(200).json({ message: 'Scoreboard successfully submitted' });
  } catch (error) {
    console.error('Error submitting match scores:', error);
    res.status(500).json({ error: 'An error occurred while submitting the scores' });
  }
};
