import { defineConfig, devices } from '@playwright/test';

/**
 * One Playwright project per target, each with its own spec folder:
 *
 *   - pro   → ./pro against production (BASE_URL sets the URL).
 *   - local → ./local against the DDEV site. Every test gets its own SQLite
 *             copy of the DDEV database (@lullabot/playwright-drupal); the
 *             drupal-setup project builds the template first.
 *
 * Pick one with --project; with no flag they all run.
 *
 * @see https://playwright.dev/docs/test-configuration
 */
export default defineConfig({
  /* Baselines under ./snapshots/<project>/<spec file>/, so targets never share
     or overwrite each other's screenshots. */
  snapshotPathTemplate: 'snapshots/{projectName}/{testFileName}/{arg}-{platform}{ext}',
  fullyParallel: true,
  /* Fail the build on CI if you accidentally left test.only in the source code. */
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 2 : 0,
  workers: process.env.CI ? 1 : undefined,
  /* Reporters: HTML for humans, JUnit XML for CI, list for console, JSON for
     playwright-drupal's summaries. */
  reporter: [
    ['list'],
    ['html', { open: 'never' }],
    ['junit', { outputFile: 'test-results/junit/results.xml' }],
    ['json', { outputFile: 'test-results/results.json' }],
  ],
  use: {
    trace: 'on-first-retry',
  },

  projects: [
    {
      name: 'pro',
      testDir: './pro',
      use: { ...devices['Desktop Chrome'], baseURL: process.env.BASE_URL || 'https://example.com' },
    },
    {
      name: 'drupal-setup',
      testDir: './local',
      testMatch: /drupal\.setup\.ts/,
    },
    {
      name: 'local',
      testDir: './local',
      dependencies: ['drupal-setup'],
      use: { ...devices['Desktop Chrome'], baseURL: process.env.DDEV_PRIMARY_URL },
    },
  ],
});
