import express from "express";
import { createUserTeam, getPlayersByTeamId, getUserTeams, getUserTeamsByMatch } from "../controller/user.team.controller";
import { requireAuth } from "../middleware/auth";

const userTeamRouter = express.Router();

userTeamRouter.get('/all', requireAuth, getUserTeams);
userTeamRouter.post('/create/:matchId', requireAuth, createUserTeam);
userTeamRouter.get('/match/:matchId', requireAuth, getUserTeamsByMatch);
userTeamRouter.get('/players/:id', getPlayersByTeamId);

export default userTeamRouter;
