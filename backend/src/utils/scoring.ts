const POINTS_PER_RUN = 1;
const POINTS_PER_WICKET = 10;
export const CAPTAIN_MULTIPLIER = 2;
export const VICE_CAPTAIN_MULTIPLIER = 1.5;

export const basePoints = (runs: number, wickets: number): number =>
  POINTS_PER_RUN * runs + POINTS_PER_WICKET * wickets;
