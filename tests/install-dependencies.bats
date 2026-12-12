#!/usr/bin/env bats

# Unit tests for scripts/aljibe-install-dependencies.sh.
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

  export DDEV_CALLS_LOG="${BATS_TEST_TMPDIR}/ddev-calls.log"
  : > "${DDEV_CALLS_LOG}"
  export ADDON_LIST="${BATS_TEST_TMPDIR}/addons"
  : > "${ADDON_LIST}"

  mkdir -p "${BATS_TEST_TMPDIR}/bin"
  printf '%s\n' '#!/bin/bash' \
    'echo "$*" >> "${DDEV_CALLS_LOG}"' \
    '[[ "$*" == "add-on list"* ]] && cat "${ADDON_LIST}"' \
    'exit 0' > "${BATS_TEST_TMPDIR}/bin/ddev"
  chmod +x "${BATS_TEST_TMPDIR}/bin/ddev"
  export PATH="${BATS_TEST_TMPDIR}/bin:${PATH}"

  # The script looks for aljibe.yaml to tell an update from a first install.
  cd "${BATS_TEST_TMPDIR}"
  touch aljibe.yaml
}

@test "updating Aljibe updates an installed ddev-playwright" {
  echo "│ ddev-playwright │ v0.6.2 │ Lullabot/ddev-playw… │" > "${ADDON_LIST}"

  run "${DIR}/scripts/aljibe-install-dependencies.sh"
  assert_success
  run cat "${DDEV_CALLS_LOG}"
  assert_line "add-on get lullabot/ddev-playwright"
}

@test "updating Aljibe does not add ddev-playwright" {
  run "${DIR}/scripts/aljibe-install-dependencies.sh"
  assert_success
  run cat "${DDEV_CALLS_LOG}"
  refute_line "add-on get lullabot/ddev-playwright"
}
