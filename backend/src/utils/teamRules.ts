export const TEAM_SIZE = 11;
export const MAX_PLAYERS_PER_TEAM = 7;
export const TOTAL_CREDITS = 100;

interface SelectablePlayer {
  teamId: string;
  credits: number;
}

interface TeamSelection {
  playerIds: string[];
  captainId: string;
  viceCaptainId: string;
  /** The rows found for `playerIds`. */
  players: SelectablePlayer[];
  teamAId: string;
  teamBId: string;
}

/** Returns why a fantasy team breaks the rules, or null when it is valid. */
export const findTeamError = (selection: TeamSelection): string | null => {
  const { playerIds, captainId, viceCaptainId, players, teamAId, teamBId } = selection;

  if (players.length !== TEAM_SIZE) return 'Some players are invalid or not found';

  const teamACount = players.filter((player) => player.teamId === teamAId).length;
  const teamBCount = players.filter((player) => player.teamId === teamBId).length;

  if (teamACount + teamBCount !== TEAM_SIZE) return 'All players must belong to the teams in this match';
  if (teamACount > MAX_PLAYERS_PER_TEAM || teamBCount > MAX_PLAYERS_PER_TEAM) {
    return `Each team can have a maximum of ${MAX_PLAYERS_PER_TEAM} players`;
  }

  const credits = players.reduce((total, player) => total + player.credits, 0);
  if (credits > TOTAL_CREDITS) return `A team can use at most ${TOTAL_CREDITS} credits`;

  if (!playerIds.includes(captainId) || !playerIds.includes(viceCaptainId)) {
    return 'Captain and Vice-Captain must be part of the team';
  }
  if (captainId === viceCaptainId) return 'Captain and Vice-Captain cannot be the same player';

  return null;
};
