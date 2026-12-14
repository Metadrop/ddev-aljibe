import { test } from '@playwright/test';
import { PageBase } from '../src/pages/page-base';

// Mirrors tests/behat/common/features/404.feature.
const URLS = ['/url-not-found'];

/**
 * Ensures the given URL returns a 404 response.
 */
function urlReturns404(url: string) {
  test(`${url} returns 404`, { tag: ['@functional'] }, async ({ page }) => {
    const pageBase = new PageBase(page);
    const response = await pageBase.visit(url);
    pageBase.expectResponseStatus(response, 404);
  });
}

// Tests that non-existent pages return 404.
test.describe('404 pages', () => {
  for (const url of URLS) {
    urlReturns404(url);
  }
});
