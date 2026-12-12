import { test } from '@playwright/test';
import { PageBase } from '../src/pages/page-base';

// Mirrors tests/behat/common/features/403.feature.
const URLS = ['/admin', '/user/register'];

/**
 * Ensures the given URL returns a 403 response.
 */
function urlReturns403(url: string) {
  test(`${url} returns 403`, { tag: ['@functional'] }, async ({ page }) => {
    const pageBase = new PageBase(page);
    const response = await pageBase.visit(url);
    pageBase.expectResponseStatus(response, 403);
  });
}

// Tests that restricted pages return 403.
test.describe('403 pages', () => {
  for (const url of URLS) {
    urlReturns403(url);
  }
});
