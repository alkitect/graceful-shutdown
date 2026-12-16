# Changelog

## 0.5.0 — 2026-12-16

- **Behavior (opt-in):** stale-inhibit age guard `INHIBIT_MAX_AGE_SEC` (default `0` = off): an inhibit older than N seconds is logged `inhibit stale ... ignored, file left at ...` and the poll falls through to the normal gates. The checker never deletes the file; ownership stays with whoever armed it. Unreadable mtime is never treated as stale.
- Install merges the key into existing configs; `verify-graceful-shutdown` prints the inhibit age and marks it `STALE`.
- Docs: README inhibit ownership, IMPLEMENTATION `## Inhibit kill-switch`, ADR-001 amendment. Test: `scripts/test/test-inhibit-age.sh` (runs the real checker under a tmp XDG tree), wired into `ci-check.sh`.

## 0.4.0 — 2026-09-25

- **Behavior:** default two-phase load (`PHASE_LOAD_ENABLED=1`): Phase A critical CPU (~65%) for ~10 min of streak, then Phase B 3-min rolling avg + spike. Moderate AFK background CPU can power off; GPU / bulk net / backup still pause.
- Grace and poweroff abort use instant critical/spike only (not Phase B avg); sample failure fail-closed.
- Install merge appends `PHASE_*` keys; clears `load-window.tsv` on first PHASE append; banner documents kill-switches including `PHASE_LOAD_ENABLED=0`.
- Legacy: `PHASE_LOAD_ENABLED=0` restores single-threshold `CPU_MAX_PCT=10`. Soft `LOAD_WINDOW_*` / `window_warmup` are no-ops when phase mode is on.
- `CHECKER_VERSION=gs-lib-2`. Docs: ADR-001, IMPLEMENTATION (§ Migration), README Limits.

## 0.3.5 — 2026-09-14

- Install: restore timer from `automation.wanted` marker and/or `POWEROFF_ENABLED=1` (not only prior enablement snapshot). Uninstall keeps the marker unless `--purge-config`.
- Helper: vendored `scripts/lib/automation-wanted.sh`; ci-check covers marker/purge/POWEROFF matrix and README em-dash ban.
- Docs: Quick start / Limits document restore triggers and rollback triad.

## 0.3.4 — 2026-09-14

- Docs: portal README (Try dry-run before enable, Issues help, Releases surface).
- Install: restore `idle-low-load-shutdown.timer` when it was already enabled/active; warn if `POWEROFF_ENABLED=1` but the timer is disabled. Uninstall prints that live polling stops.
- Tip catch-up: CI tmp systemctl skip, Ko-fi Support section, path scrub.

## 0.3.3 — 2026-08-15
- CI: bump `actions/checkout` to v5 (Node 24; silences Node 20 deprecation warning).

## 0.3.2 — 2026-08-15

- CI: pin `XDG_CONFIG_HOME` / `XDG_STATE_HOME` under tmp `HOME` so install/uninstall assertions pass on GitHub Actions.

## 0.3.1 — 2026-08-15

- Initial public extract from private Linux customization topic.
- Variant A layout: `scripts/lib/{idle,load,net,backup}.sh`, `scripts/test/test-policy-math.sh`.
- Install deploys libs to `~/.local/bin/graceful-shutdown-lib/`; uninstall removes verify + libs.
- Lib-aware verify (`GS_TOPIC_ROOT` / repo resolve; FAIL if installed without root).
- `CHECKER_VERSION=gs-lib-1` (structure peel; policy behavior unchanged from pre-extract topic).
- CI: `bash -n`, policy math, `ci-check.sh` (forbidden refs, safety defaults, install/uninstall round-trip).
