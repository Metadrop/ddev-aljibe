import { test } from '../src/fixtures/drupal-site';
import { DrupalConfig } from '../src/drupal/drupal-config';
import { PageBase } from '../src/pages/page-base';

/**
 * Ensures the home page of the test site is served and shows the site name.
 */
function homePageShowsSiteName() {
  test('the home page returns 200 and its title shows the site name', { tag: ['@functional'] }, async ({ page }) => {
    const pageBase = new PageBase(page);
    const response = await pageBase.visit('/');
    pageBase.expectResponseStatus(response, 200);
    await pageBase.expectTitleContains(await DrupalConfig.siteName());
  });
}

// Tests the home page of the DDEV site.
test.describe('home page', () => {
  homePageShowsSiteName();
});
