import assert from 'node:assert/strict';
import { test } from 'node:test';
import { findTeamError } from '../src/utils/teamRules';

const select = (teamACount: number, overrides = {}, credits = 9) => {
  const players = Array.from({ length: 11 }, (_, i) => ({ teamId: i < teamACount ? 'A' : 'B', credits }));
  return {
    playerIds: players.map((_, i) => `p${i}`),
    captainId: 'p0',
    viceCaptainId: 'p1',
    players,
    teamAId: 'A',
    teamBId: 'B',
    ...overrides,
  };
};

test('accepts a valid team, including the 7-4 split', () => {
  assert.equal(findTeamError(select(6)), null);
  assert.equal(findTeamError(select(7)), null);
});

test('rejects more than 7 players from one side', () => {
  assert.match(findTeamError(select(8))!, /maximum of 7/);
  assert.match(findTeamError(select(3))!, /maximum of 7/);
});

test('rejects players from outside the match', () => {
  assert.match(findTeamError(select(6, { teamBId: 'C' }))!, /teams in this match/);
});

test('rejects a team over 100 credits', () => {
  assert.match(findTeamError(select(6, {}, 10))!, /100 credits/);
});

test('rejects a missing or duplicated captain', () => {
  assert.match(findTeamError(select(6, { captainId: undefined }))!, /part of the team/);
  assert.match(findTeamError(select(6, { viceCaptainId: 'p0' }))!, /same player/);
});
