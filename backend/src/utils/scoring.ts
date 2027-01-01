const POINTS_PER_RUN = 1;
const POINTS_PER_WICKET = 10;
export const CAPTAIN_MULTIPLIER = 2;
export const VICE_CAPTAIN_MULTIPLIER = 1.5;

export const basePoints = (runs: number, wickets: number): number =>
  POINTS_PER_RUN * runs + POINTS_PER_WICKET * wickets;

/** Orders by points and gives equal scores the same rank: 1, 1, 3. */
export const rankByPoints = <T extends { points: number }>(teams: T[]): Array<T & { rank: number }> => {
  const sorted = [...teams].sort((a, b) => b.points - a.points);
  return sorted.map((team) => ({
    ...team,
    rank: sorted.findIndex((other) => other.points === team.points) + 1,
  }));
};
