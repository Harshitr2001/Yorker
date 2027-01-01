import assert from 'node:assert/strict';
import { test } from 'node:test';
import { basePoints } from '../src/utils/scoring';

test('scores 1 point per run and 10 per wicket', () => {
  assert.equal(basePoints(45, 2), 65);
});
