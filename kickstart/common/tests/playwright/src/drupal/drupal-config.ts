import { execDrushInTestSite } from '@lullabot/playwright-drupal';

/**
 * Configuration read through Drush from the current test site.
 */
export class DrupalConfig {
  /**
   * The site name (`name` in `system.site`).
   */
  static async siteName(): Promise<string> {
    const result = await execDrushInTestSite(`php:eval 'echo \\Drupal::config("system.site")->get("name");'`);
    return result.stdout.trim();
  }
}
