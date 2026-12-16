#!/usr/bin/env bash
# Stale-inhibit age guard smoke tests: drive the real checker under a throwaway
# HOME/XDG tree. No poweroff (POWEROFF_ENABLED=0 + DRY_RUN=1) and no systemd.
# Exit 1 on failure.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "OK: $*"; }

tmp="$(mktemp -d)"
cleanup() { rm -rf "${tmp}"; }
trap cleanup EXIT

export HOME="${tmp}/home"
export XDG_CONFIG_HOME="${tmp}/config"
export XDG_STATE_HOME="${tmp}/state"
export XDG_RUNTIME_DIR="${tmp}/run"
mkdir -p "${HOME}" "${XDG_CONFIG_HOME}" "${XDG_STATE_HOME}" "${XDG_RUNTIME_DIR}"
chmod 700 "${XDG_RUNTIME_DIR}"

CFG_DIR="${XDG_CONFIG_HOME}/graceful-shutdown"
LOG="${XDG_STATE_HOME}/graceful-shutdown/check.log"
INHIBIT="${CFG_DIR}/inhibit"
CHECKER="${ROOT}/scripts/idle-low-load-shutdown.sh"
mkdir -p "${CFG_DIR}"

seed_config() { # $1 = INHIBIT_MAX_AGE_SEC value, or "none" to omit the key
  {
    echo "POWEROFF_ENABLED=0"
    echo "DRY_RUN=1"
    echo "LOG_TO_JOURNAL=0"
    if [[ "$1" != "none" ]]; then
      echo "INHIBIT_MAX_AGE_SEC=$1"
    fi
  } >"${CFG_DIR}/config"
}

run_checker() { # writes ${LOG}; fails the test if the checker itself errors
  mkdir -p "$(dirname "${LOG}")"
  : >"${LOG}"
  if ! bash "${CHECKER}"; then
    fail "checker exited non-zero"
  fi
  [[ -s "${LOG}" ]] || fail "checker wrote no log"
}

fresh_inhibit() { rm -f "${INHIBIT}"; touch "${INHIBIT}"; }
stale_inhibit() { # mtime two hours old
  rm -f "${INHIBIT}"
  touch -d "@$(( $(date +%s) - 7200 ))" "${INHIBIT}"
}

# 1. Guard off (key absent) + old inhibit => honored, policy paused.
seed_config none
stale_inhibit
run_checker
grep -q 'decision=inhibit' "${LOG}" || fail "guard off: stale inhibit must pause the policy"
grep -q 'inhibit file present' "${LOG}" || fail "guard off: missing inhibit event"
ok "guard off (default) honors an old inhibit"

# 2. Guard on + fresh inhibit => still honored (age below TTL).
seed_config 60
fresh_inhibit
run_checker
grep -q 'decision=inhibit' "${LOG}" || fail "guard on: young inhibit must pause the policy"
ok "guard on honors an inhibit younger than INHIBIT_MAX_AGE_SEC"

# 3. Guard on + old inhibit => ignored: policy falls through, file untouched.
seed_config 60
stale_inhibit
run_checker
grep -q 'inhibit stale' "${LOG}" || fail "guard on: stale inhibit must be logged"
if grep -q 'decision=inhibit' "${LOG}"; then
  fail "guard on: stale inhibit must not pause the policy"
fi
[[ -f "${INHIBIT}" ]] || fail "stale inhibit must not be deleted by the checker"
ok "guard on ignores an inhibit older than INHIBIT_MAX_AGE_SEC and leaves the file"

# 4. Guard on + zero TTL => off.
seed_config 0
stale_inhibit
run_checker
grep -q 'decision=inhibit' "${LOG}" || fail "INHIBIT_MAX_AGE_SEC=0 must keep the original behavior"
ok "INHIBIT_MAX_AGE_SEC=0 is off"

echo "test-inhibit-age: OK"
