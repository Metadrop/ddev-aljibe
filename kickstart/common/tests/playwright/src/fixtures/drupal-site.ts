/**
 * Test running against its own SQLite copy of the DDEV site.
 *
 * Import `test` from this file in every spec under local/. A test only gets its
 * site when it uses the `page` or `context` fixture.
 */
export { test } from '@lullabot/playwright-drupal';
