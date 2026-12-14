import { expect } from '@playwright/test';
import type { Page, Response } from '@playwright/test';

export class PageBase {
  constructor(protected readonly page: Page) {}

  async visit(url: string): Promise<Response> {
    return this.page.goto(url, { waitUntil: 'domcontentloaded' }) as Promise<Response>;
  }

  expectResponseStatus(response: Response, expectedStatus = 200): void {
    expect(response, 'server returned a response').not.toBeNull();
    expect(response.status(), `response status is ${expectedStatus}`).toBe(expectedStatus);
  }

  /**
   * Expect the page title to contain the given text.
   */
  async expectTitleContains(text: string): Promise<void> {
    // An empty text would match any title.
    expect(text, 'expected title text').not.toBe('');
    const escaped = text.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    await expect(this.page).toHaveTitle(new RegExp(escaped));
  }
}
