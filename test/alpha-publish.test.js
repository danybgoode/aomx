import { jest } from '@jest/globals';

// Mock dependencies to isolate the script logic
jest.mock('../src/funnel/postgres.mjs', () => {
  return {
    PostgresFunnel: class {
      constructor() {}
      async report() {
        return { readings: [], observed_days: [] };
      }
      get pool() {
        return { query: jest.fn().mockResolvedValue({ rows: [] }) };
      }
      async close() {}
    }
  };
});

jest.mock('../src/funnel/publisher.mjs', () => ({
  publishPlan: () => []
}));

jest.mock('@golden-frijoles/sdk', () => ({
  createGrowthEngineClient: () => ({
    pushInputValues: () => ({ ok: false, mismatchedDuplicates: [] })
  })
}));

// Minimal required environment variables
process.env.AOMX_DATABASE_URL = 'postgres://user:pass@localhost/db';
process.env.AOMX_GROWTH_ENGINE_API_KEY = 'key';
process.env.AOMX_VERIFIED_KEY_SHA256 = require('crypto').createHash('sha256').update('key').digest('hex');
process.env.AOMX_VERIFIED_PROJECT = 'aomx';
process.env.GOLDEN_FRIJOLES_URL = 'http://example.com';

// Ensure the script runs in "send" mode
process.argv.push('--send');

// Import the script; it should complete without throwing due to the conflict handling change
await import('../scripts/alpha-publish.mjs');
