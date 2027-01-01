import assert from 'node:assert/strict';
import { test } from 'node:test';
import { basePoints, rankByPoints } from '../src/utils/scoring';

test('scores 1 point per run and 10 per wicket', () => {
  assert.equal(basePoints(45, 2), 65);
});

test('ranks by points and shares the rank on a tie', () => {
  const ranked = rankByPoints([
    { id: 'low', points: 10 },
    { id: 'top', points: 50.5 },
    { id: 'tied', points: 50.5 },
  ]);
  assert.deepEqual(ranked.map(({ id, rank }) => [id, rank]), [['top', 1], ['tied', 1], ['low', 3]]);
});
