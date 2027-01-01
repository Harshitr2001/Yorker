import { Request, Response } from 'express';
import { Op } from 'sequelize';
import { sequelize } from '../database';
import { MatchModel } from '../models/match';
import { PlayerModel } from '../models/player';
import { TeamModel } from '../models/team';
import { UserTeamModel, UserTeamPlayerModel } from '../models/userTeam';
import { findTeamError, TEAM_SIZE } from '../utils/teamRules';

const PLAYER_WITH_TEAM = { model: PlayerModel, include: [{ model: TeamModel }] };

export const createUserTeam = async (req: Request, res: Response): Promise<void> => {
  try {
    const { matchId } = req.params;
    const { players: playerIds, captainId, viceCaptainId } = req.body;

    const match = await MatchModel.findByPk(matchId);
    if (!match) {
      res.status(404).json({ error: 'Match not found' });
      return;
    }
    if (match.dataValues.isCompleted) {
      res.status(400).json({ error: 'This match is already completed' });
      return;
    }
    if (!Array.isArray(playerIds) || playerIds.length !== TEAM_SIZE) {
      res.status(400).json({ error: `${TEAM_SIZE} players are required to create a team` });
      return;
    }

    const foundPlayers = await PlayerModel.findAll({ where: { id: { [Op.in]: playerIds } } });
    const teamError = findTeamError({
      playerIds,
      captainId,
      viceCaptainId,
      players: foundPlayers.map((player) => player.dataValues),
      teamAId: match.dataValues.teamAId,
      teamBId: match.dataValues.teamBId,
    });
    if (teamError) {
      res.status(400).json({ error: teamError });
      return;
    }

    // One transaction, so a failure never leaves a team without players.
    const userTeam = await sequelize.transaction(async (transaction) => {
      const created = await UserTeamModel.create({ userId: req.currentUser.id, matchId }, { transaction });
      await UserTeamPlayerModel.bulkCreate(
        foundPlayers.map(({ dataValues: { id } }) => ({
          userTeamId: created.dataValues.id,
          playerId: id,
          isCaptain: id === captainId,
          isViceCaptain: id === viceCaptainId,
          points: 0,
        })),
        { transaction }
      );
      return created;
    });

    res.status(201).json({ message: 'Team created successfully', userTeam });
  } catch (error) {
    console.error('Error creating user team:', error);
    res.status(500).json({ error: 'An error occurred while creating the team' });
  }
};

export const getUserTeams = async (req: Request, res: Response): Promise<void> => {
  try {
    const userTeams = await UserTeamModel.findAll({
      where: { userId: req.currentUser.id },
      include: [
        { model: UserTeamPlayerModel, as: 'userTeamPlayers', include: [{ model: PlayerModel }] },
        { model: MatchModel, as: 'match' },
      ],
    });

    res.status(200).json({ userTeams });
  } catch (error) {
    console.error('Error fetching user teams:', error);
    res.status(500).json({ error: 'An error occurred while fetching user teams' });
  }
};

export const getUserTeamsByMatch = async (req: Request, res: Response): Promise<void> => {
  try {
    const { matchId } = req.params;

    const userTeams = (await UserTeamModel.findAll({
      where: { matchId, userId: req.currentUser.id },
      order: [['createdAt', 'ASC']],
      raw: true,
      nest: true,
      include: [
        {
          model: MatchModel,
          include: [
            { model: TeamModel, as: 'teamA', attributes: ['id', 'name', 'logo'] },
            { model: TeamModel, as: 'teamB', attributes: ['id', 'name', 'logo'] },
          ],
        },
      ],
    })) as any[];

    const leaders = (await UserTeamPlayerModel.findAll({
      where: {
        userTeamId: userTeams.map((team) => team.id),
        [Op.or]: [{ isCaptain: true }, { isViceCaptain: true }],
      },
      raw: true,
      nest: true,
      include: [PLAYER_WITH_TEAM],
    })) as any[];

    const response = userTeams.map((team) => {
      const teamLeaders = leaders.filter((player) => player.userTeamId === team.id);
      return {
        ...team,
        captain: teamLeaders.find((player) => player.isCaptain) ?? null,
        viceCaptain: teamLeaders.find((player) => player.isViceCaptain) ?? null,
      };
    });

    res.status(200).json(response);
  } catch (error) {
    console.error('Error fetching user teams for the match:', error);
    res.status(500).json({ error: 'An error occurred while fetching user teams for the match' });
  }
};

export const getPlayersByTeamId = async (req: Request, res: Response): Promise<void> => {
  try {
    const userTeam = await UserTeamModel.findOne({
      where: { id: req.params.id },
      include: [
        {
          model: MatchModel,
          include: [
            { model: TeamModel, as: 'teamA' },
            { model: TeamModel, as: 'teamB' },
          ],
        },
        { model: UserTeamPlayerModel, as: 'userTeamPlayers', include: [PLAYER_WITH_TEAM] },
      ],
    });

    if (!userTeam) {
      res.status(404).json({ error: 'Team not found' });
      return;
    }

    const { userTeamPlayers: players, ...team } = userTeam.toJSON() as any;
    res.status(200).json({
      ...team,
      captain: players.find((player: any) => player.isCaptain) ?? null,
      viceCaptain: players.find((player: any) => player.isViceCaptain) ?? null,
      players,
    });
  } catch (error) {
    console.error('Error fetching team players:', error);
    res.status(500).json({ error: 'An error occurred while fetching the team' });
  }
};
