import { Request, Response } from 'express';
import { TournamentModel } from '../models/tournament';
import { cacheKeys, getOrLoad } from '../redis/cache';

export const getAllTournaments = async (_req: Request, res: Response): Promise<void> => {
  try {
    const tournaments = await getOrLoad(cacheKeys.tournaments(), () =>
      TournamentModel.findAll({ where: { isActive: true } })
    );
    res.status(200).json(tournaments);
  } catch (error) {
    console.error('Error fetching tournaments:', error);
    res.status(500).json({ error: 'Something went wrong' });
  }
};
