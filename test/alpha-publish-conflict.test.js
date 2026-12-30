import { jest } from '@jest/globals';
import { createHash } from 'node:crypto';

// Mock PostgresFunnel to simulate an existing conflicting publication
jest.mock('../src/funnel/postgres.mjs', () => {
  return {
    PostgresFunnel: class {
      async report() {
        return {
          readings: [
            {
              key: 'metric1',
              day: '2026-12-14',
              numerator: 1,
              denominator: 2,
              status: 'final',
              value: 50,
            },
          ],
          observed_days: [],
        };
      }
      get pool() {
        return {
          async connect() {
            return {
              async query(sql) {
                // Return a conflicting row for metric1 on the same day
                if (sql.includes('select metric_key, day')) {
                  return {
                    rows: [
                      {
                        metric_key: 'metric1',
                        day: new Date('2026-12-14'),
                        value: '100', // different value -> conflict
                        numerator: 1,
                        denominator: 2,
                        reading_hash: 'differenthash',
                      },
                    ],
                  };
                }
                return { rows: [] };
              },
              release() {},
            };
          },
        };
      }
      async close() {}
    },
  };
});

// Mock publisher utilities
jest.mock('../src/funnel/publisher.mjs', () => ({
  publishPlan: () => [
    {
      key: 'metric1',
      values: [{ occurredOn: '2026-12-14', value: 50 }],
    },
  ],
  pushFailure: () => null,
}));

// Mock Golden Frijoles SDK client – successful push (no conflict at push time)
jest.mock('@golden-frijoles/sdk', () => ({
  createGrowthEngineClient: () => ({
    pushInputValues: () => ({ ok: true, mismatchedDuplicates: [] }),
  }),
}));

// Set required environment variables
process.env.AOMX_DATABASE_URL = 'postgres://test';
process.env.AOMX_GROWTH_ENGINE_API_KEY = 'testkey';
process.env.AOMX_VERIFIED_KEY_SHA256 = createHash('sha256').update('testkey').digest('hex');
process.env.AOMX_VERIFIED_PROJECT = 'aomx';

// Ensure the script runs in "send" mode
process.argv = ['node', 'scripts/alpha-publish.mjs', '--send'];

// Import the script – top‑level await runs the publish logic
await import('../scripts/alpha-publish.mjs');

// The script should not throw but should set a non‑zero exit code due to conflicts
expect(process.exitCode).toBe(1);
