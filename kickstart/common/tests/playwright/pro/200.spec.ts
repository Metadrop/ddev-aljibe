import { test } from '@playwright/test';
import { PageBase } from '../src/pages/page-base';

// Mirrors tests/behat/pro/features/200.feature.
const URLS = ['/user/login'];

/**
 * Ensures the given URL returns a 200 response.
 */
function urlReturns200(url: string) {
  test(`${url} returns 200`, { tag: ['@functional'] }, async ({ page }) => {
    const pageBase = new PageBase(page);
    const response = await pageBase.visit(url);
    pageBase.expectResponseStatus(response, 200);
  });
}

// Tests that public pages return 200.
test.describe('200 pages', () => {
  for (const url of URLS) {
    urlReturns200(url);
  }
});
