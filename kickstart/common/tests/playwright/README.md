# Playwright tests

End-to-end tests powered by [Playwright](https://playwright.dev/) and
[`@lullabot/playwright-drupal`](https://lullabot.github.io/playwright-drupal/latest/).

## Structure

```
playwright.config.ts   # projects, base URLs and reporters
src/pages/             # page objects
src/fixtures/          # Playwright fixtures
src/drupal/            # Drush helpers for the per-test Drupal site
pro/                   # specs run against production
local/                 # specs run against DDEV, one Drupal site per test
```

## Projects

Pick one with `--project`; with no flag every project runs.

| Project | Folder | Base URL | Drupal |
|---------|--------|----------|--------|
| `pro` | `pro/` | `BASE_URL`, or `https://example.com` | none, remote site |
| `local` | `local/` | `DDEV_PRIMARY_URL` | own SQLite copy of the DDEV site per test |
| `drupal-setup` | `local/drupal.setup.ts` | — | builds the SQLite template; `local` depends on it |

Set your production URL as the default in `playwright.config.ts`. Add a remote
environment by adding a project like `pro` with its own folder.

## Running

The [`Lullabot/ddev-playwright`](https://github.com/Lullabot/ddev-playwright)
add-on puts the browsers into the web image, matching the `@playwright/test`
version in `package-lock.json`. `ddev install-playwright` builds that image. Skip
this if you already installed them from the Aljibe assistant.

The `local` project needs an installed site, for example with `ddev setup` on a
cloned project.

```bash
ddev install-playwright                        # once: rebuild the web image with the browsers
ddev configure-playwright                      # once: add the per-test site settings to settings.php

ddev playwright test                           # every project
ddev playwright test --project=local           # DDEV, one Drupal site per test
ddev playwright test --project=pro             # production, default URL
ddev playwright test --project=local --headed  # watch it on port 8444 of the DDEV site
ddev playwright show-report                    # HTML report on port 9324 of the DDEV site
```

DDEV does not forward host variables to `ddev playwright`. To run `pro` against
another site, pass `BASE_URL` inside the web container:

```bash
ddev exec -d /var/www/html/tests/playwright 'BASE_URL=https://example.com npx playwright test --project=pro'
```

After bumping `@playwright/test`, run `ddev restart` so the image gets the
matching browsers.

Do **not** pass `--reporter=...`: it overrides the reporters of
`playwright.config.ts` and the JUnit XML would not be generated.

## Per-test Drupal sites (local)

Every `local` test gets its own Drupal site, so it can create, edit or delete
anything without touching the DDEV database or other workers.

The `local` project needs a home page that returns 200 to anonymous users:
`@lullabot/playwright-drupal` checks `/` before every local test. Minimal meets
this (its home page is the login form). Standard on Drupal 11.5 does not,
because its home page is `/admin/welcome`, which only administrators can see.
The Aljibe assistant already sets `/user/login` as the home page; for a site
installed in another way, point it to a public page, for example:

```bash
ddev drush cset -y system.site page.front /user/login
```

1. **Template.** `drupal-setup` runs `task playwright:install` when
   `/tmp/sqlite/.ht.sqlite` is missing. The `playwright:install:hook` task of
   `Taskfile.yml`, in the project root, converts the DDEV database to SQLite.
2. **Per test.** `playwright:prepare` copies the template and the
   `sites/default` settings, and `playwright:prepare:hook` links the public
   files into the test site. A cookie routes the browser to that site;
   `execDrushInTestSite()` routes Drush to it.
3. **After the test** the copy and the links are deleted. Files a test writes
   into a linked folder (uploads, image styles) land in the real
   `sites/default/files`.

`sites/default/settings.php` includes the package's `settings.playwright.php`,
which does the routing. `ddev configure-playwright [site]` adds that include,
and so does `ddev site-install`.

The template lives in memory, so `ddev restart` clears it. `ddev site-install`,
and so `ddev setup`, delete it too. After changing the DDEV database in another
way, such as `drush si`, `drush cim` or `ddev import-db`, delete it yourself:

```bash
ddev exec rm /tmp/sqlite/.ht.sqlite   # the next local run rebuilds it
```

## Conventions

- **Page objects in `src/pages/`, fixtures in `src/fixtures/`.** One class per
  file. The filename is the kebab-case of the class name.
- **Page object classes are prefixed `Page`** and extend `PageBase`.
- **No `describe`/`test` nesting.** Declare one documented named function per
  test at module level, each with a single `test(...)` call, and let the
  trailing `test.describe()` do nothing but call them. Parameterised tests take
  their arguments from a module-level `const` and are called in a loop. See
  `pro/200.spec.ts`.
- **User-facing locators.** Prefer `getByRole` / `getByLabel` over CSS or `id`
  selectors.
- **Actions and assertions are separate functions.** Functions that act start
  with a verb (`accept…`, `fill…`, `go…`); functions that assert start with
  `expect…`.
- **No direct Playwright calls in specs.** Specs call `src/` helpers; raw
  `page.*` calls stay in `src/`.
- **Web-first assertions.** Use Playwright's auto-retrying `expect()` rather
  than manual waits.
- **Tags.** Give every test a category tag, like `@functional`, and filter with
  `--grep` / `--grep-invert`.

## Reports

Generated on every run:

- **List**: progress in the console.
- **HTML**: `playwright-report/`, served by `ddev playwright show-report`.
- **JUnit XML**: `test-results/junit/results.xml`.
