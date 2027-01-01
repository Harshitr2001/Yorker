import express from "express";
import { getMatchesByTournament, getMatchLeaderBoard, getPlayersByMatch, submitMatchScores } from "../controller/match.controller";
import { requireScoreKey } from "../middleware/auth";

const matchRouter = express.Router();

matchRouter.get('/all/:tournamentId',getMatchesByTournament);
matchRouter.get('/all-players/:matchId',getPlayersByMatch);
matchRouter.get('/leader-board/:matchId',getMatchLeaderBoard);
matchRouter.post('/submit-scores/:matchId', requireScoreKey, submitMatchScores);

export default matchRouter;