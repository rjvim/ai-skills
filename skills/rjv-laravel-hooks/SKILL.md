---
name: rjv-laravel-hooks
description: "Mechanism: install the Laravel pre-push hook (database-reset guard, Pint, PHPStan, ratchets, touched Pest files) in under 60 seconds. Use when a Laravel repo has no pre-push hook or pushes reach CI untested. The stack-agnostic protected-files guard (check-edits.sh, .protected-paths) lives in rjv-diff-checklist; when checks run lives in rjv-verify."
---

# Laravel pre-push hooks

`scripts/pre-push` runs cheap checks on files the push changes, stopping
at the first failure, on macOS bash 3.2. Each step skips itself when its
tool or script is absent:

`check-edits` -> `database-reset guard` -> `pint --test` -> `phpstan` -> `ratchet-check.sh` -> `touched Pest files`

The stack-agnostic protected-files guard (`check-edits.sh`,
`.protected-paths`, CI guard) lives in `rjv-diff-checklist`. Set up
`.protected-paths` on `main` first (`rjv-diff-checklist`) before
enabling this hook.

## 1. Install the hook

Run every step on a clean checkout of `main` first. A step that already
fails on `main` blocks every push from day one; fix it in its own commit
before the hook goes live (raising a baseline is a protected edit).

1. Copy `scripts/pre-push` from this skill and `scripts/check-edits.sh`
   from `rjv-diff-checklist` into the repo's `.githooks/`, executable.
2. Run `git config core.hooksPath .githooks`, and add the same command
   to `composer.json` `post-install-cmd` so every clone gets it.
3. Set what Pest runs. Default is touched test files with
   `--exclude-group=browser`. When the repo has a no-database group,
   set `PREPUSH_PEST_ARGS="--group=ci-nodb"` in the hook's first lines.
4. The database guard blocks `RefreshDatabase`, `DatabaseTruncation`
   and `DatabaseMigrations` in touched tests and `tests/Pest.php`,
   unless a comment opens before the word (namespaced `use` imports are
   ignored). Use `DatabaseTransactions`.

Done when a push that touches one PHP file runs every present step.

## 2. Hold the 60-second budget

The hook prints its time and warns past `PREPUSH_BUDGET` (60 s). A slow
hook gets bypassed, so fix the slowest step before adding one. Heavy
suites stay out of the hook (`rjv-verify` phase 4): full Pest, browser
tests and production builds run before a release or in CI.

**Never push with `--no-verify`.** When the hook is wrong, fix the hook
in its own commit with the explanation line (`rjv-diff-checklist`), then
push.

Done when three real pushes each pass in under 60 s.

## Tested

- 2026-11-19, throwaway repo with stub tools under bash 3.2: clean
  change ran all steps; unexplained baseline edit failed; same edit with
  explanation passed; `RefreshDatabase` failed while commented-out one
  in `tests/Pest.php` passed; deleting `.protected-paths` in the same
  push still failed.
- 2026-11-20, first real Laravel install: namespaced
  `use ...\RefreshDatabase;` import in `tests/Pest.php` blocked pushes
  until the guard skipped import lines; a red ratchet on `main` would
  have blocked every push; protecting specs or running the CI guard on
  release merges would have failed most pushes.
