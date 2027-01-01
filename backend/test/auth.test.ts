import assert from 'node:assert/strict';
import { test } from 'node:test';
import { config } from '../src/config';
import { requireScoreKey } from '../src/middleware/auth';

const submitWith = (configured: string, provided?: string): number => {
  config.SCORE_SUBMIT_KEY = configured;
  let status = 200;
  const res = { status: (code: number) => { status = code; return { json: () => undefined }; } };
  requireScoreKey({ get: () => provided } as any, res as any, () => undefined);
  return status;
};

test('scores can only be submitted with the configured key', () => {
  assert.equal(submitWith('secret', 'secret'), 200);
  assert.equal(submitWith('secret', 'wrong'), 401);
  assert.equal(submitWith('secret'), 401);
});

test('submission is closed when no key is configured', () => {
  assert.equal(submitWith(''), 401);
  assert.equal(submitWith('', ''), 401);
});
