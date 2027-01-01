import { createHash, timingSafeEqual } from 'crypto';
import { NextFunction, Request, Response } from 'express';
import { config } from '../config';
import '../types'; // declares req.currentUser

/** Rejects requests that did not carry a valid access token. */
export const requireAuth = (req: Request, res: Response, next: NextFunction): void => {
  if (!req.currentUser?.id) {
    res.status(401).json({ error: 'Please log in to continue' });
    return;
  }
  next();
};

const sha256 = (value: string): Buffer => createHash('sha256').update(value).digest();

/**
 * Allows score submission only with the SCORE_SUBMIT_KEY in the x-score-key
 * header. When no key is configured, nobody can submit.
 */
export const requireScoreKey = (req: Request, res: Response, next: NextFunction): void => {
  const expected = config.SCORE_SUBMIT_KEY;
  const provided = req.get('x-score-key') ?? '';

  // Hashing first gives timingSafeEqual the equal lengths it requires.
  if (!expected || !timingSafeEqual(sha256(provided), sha256(expected))) {
    res.status(401).json({ error: 'A valid score key is required to submit scores' });
    return;
  }
  next();
};
