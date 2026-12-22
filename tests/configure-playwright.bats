#!/usr/bin/env bats

# Unit tests for commands/host/configure-playwright.
#
# These tests do not need DDEV or Docker: the real script is executed with a
# fake `ddev` binary first in PATH that records every call it receives.

setup() {
  set -eu -o pipefail
  TEST_BREW_PREFIX="$(brew --prefix 2>/dev/null || true)"
  export BATS_LIB_PATH="${BATS_LIB_PATH:-}:${TEST_BREW_PREFIX}/lib:/usr/lib/bats"
  bats_load_library bats-assert
  bats_load_library bats-support

  # shellcheck disable=SC2155
  export DIR="$(cd "$(dirname "${BATS_TEST_FILENAME}")/.." >/dev/null 2>&1 && pwd)"
  CMD="${DIR}/commands/host/configure-playwright"

  STUB_DIR="$(mktemp -d)"
  export DDEV_CALLS_LOG="${STUB_DIR}/ddev-calls.log"
  : > "${DDEV_CALLS_LOG}"

  cat > "${STUB_DIR}/ddev" <<'STUB'
#!/bin/bash
echo "$*" >> "${DDEV_CALLS_LOG}"
case "$*" in
  "drush sa --fields=host @remote."*) echo "host: remote.example.com" ;;
  "drush @self status --field=site") echo "sites/default" ;;
  "drush @second.local status --field=site") echo "sites/second" ;;
  "drush "*" status"*) echo "The alias $2 could not be found." >&2; exit 1 ;;
esac
exit 0
STUB
  chmod +x "${STUB_DIR}/ddev"

  export PATH="${STUB_DIR}:${PATH}"
  # Make star_project() believe the project is already running.
  export DDEV_PROJECT_STATUS=running
  export DDEV_APPROOT="${STUB_DIR}"
  export DDEV_DOCROOT=web
  cd "${STUB_DIR}"

  # A settings.php that already has the include DDEV appends.
  mkdir -p web/sites/default web/sites/second tests/playwright
  printf '%s\n' '<?php' "include __DIR__ . '/settings.ddev.php';" > web/sites/default/settings.php
  cp web/sites/default/settings.php web/sites/second/settings.php
  cp web/sites/default/settings.php settings.php.orig
  echo '{"devDependencies": {"@lullabot/playwright-drupal": "~2.2.0"}}' > tests/playwright/package.json
}

teardown() {
  chmod -R u+w "${STUB_DIR}"
  rm -rf "${STUB_DIR}"
}

assert_unchanged() {
  run diff settings.php.orig "$1"
  assert_success
}

@test "configure-playwright includes the settings once, after the DDEV ones" {
  run "${CMD}"
  assert_success
  assert_output "Playwright settings included in web/sites/default/settings.php."

  run "${CMD}"
  assert_success
  assert_output "web/sites/default/settings.php already includes the Playwright settings."

  run grep -c 'include $playwright_settings;' web/sites/default/settings.php
  assert_output "1"
  run grep -E 'settings\.ddev\.php|include \$playwright_settings;' web/sites/default/settings.php
  assert_line --index 0 --partial "settings.ddev.php"
  assert_line --index 1 --partial 'include $playwright_settings;'
}

@test "configure-playwright writes a read-only settings.php" {
  chmod a-w web/sites/default/settings.php web/sites/default

  run "${CMD}"
  assert_success
  run grep -c 'include $playwright_settings;' web/sites/default/settings.php
  assert_output "1"
}

@test "configure-playwright works from a subdirectory of the project" {
  cd web/sites

  run "${CMD}"
  assert_success
  run grep -c 'include $playwright_settings;' "${STUB_DIR}/web/sites/default/settings.php"
  assert_output "1"
}

@test "configure-playwright configures only the given secondary site" {
  run "${CMD}" second
  assert_success

  run grep -c 'include $playwright_settings;' web/sites/second/settings.php
  assert_output "1"
  assert_unchanged web/sites/default/settings.php
}

@test "configure-playwright does nothing without a Playwright suite" {
  rm -r tests

  run "${CMD}"
  assert_success
  assert_output --partial "Playwright settings not needed"
  assert_unchanged web/sites/default/settings.php
}

@test "configure-playwright does nothing with a suite without playwright-drupal" {
  echo '{"devDependencies": {"@playwright/test": "~1.65.1"}}' > tests/playwright/package.json

  run "${CMD}"
  assert_success
  assert_output --partial "Playwright settings not needed"
  assert_unchanged web/sites/default/settings.php
}

@test "configure-playwright fails without a settings.php and creates none" {
  rm web/sites/default/settings.php

  run "${CMD}"
  assert_failure
  assert_output --partial "web/sites/default/settings.php does not exist"
  [ ! -e web/sites/default/settings.php ]
}

@test "configure-playwright fails for an unknown alias" {
  run "${CMD}" missing
  assert_failure
  assert_output --partial "could not get the site folder of '@missing.local'"
}

@test "configure-playwright refuses a remote alias" {
  run "${CMD}" remote.prod
  assert_failure
  assert_output --partial "seems a remote alias"
  assert_unchanged web/sites/default/settings.php
}

@test "configure-playwright never touches the database" {
  run "${CMD}"
  assert_success

  run cat "${DDEV_CALLS_LOG}"
  assert_output "drush sa --fields=host @self
drush @self status --field=site"
}
