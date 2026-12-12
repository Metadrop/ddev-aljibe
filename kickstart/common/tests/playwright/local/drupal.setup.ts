import { existsSync } from 'fs';
import { test as setup } from '@playwright/test';
import { taskSync } from '@lullabot/playwright-drupal';

const TEMPLATE = '/tmp/sqlite/.ht.sqlite';

/**
 * Builds the SQLite template every local test copies, unless it exists.
 *
 * Runs as a setup project rather than globalSetup so `--project=pro` never
 * touches the local site. Delete the template to rebuild it.
 */
setup('SQLite template of the DDEV site', async () => {
  setup.setTimeout(15 * 60_000);
  if (existsSync(TEMPLATE)) {
    return;
  }
  taskSync('playwright:install', { stdio: 'inherit' });
});
