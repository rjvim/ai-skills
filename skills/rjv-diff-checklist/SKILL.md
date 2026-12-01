---
name: rjv-diff-checklist
description: "How-to: maintain a repo's diff-triggered REVIEW.md checklist and protected-files guard (check-edits.sh, .protected-paths) so review checks only fired items and a change cannot edit its own checks. Use when reviewing a diff in a repo with a checklist, when a bug escaped review or caused an incident or revert, when starting or pruning a checklist, setting up protected paths, or measuring reviewer recall. The review itself is rjv-code-review; Laravel pre-push hook installation is rjv-laravel-hooks."
---

# Diff-triggered checklist and protected checks

Past incidents become questions a reviewer asks only when the diff
touches the area that caused them.

## The file

`REVIEW.md` at the repo root holds what the reviewer pays attention to
in this code, and the checklist. One item per entry:

```text
### <short name>
Trigger: <readable from a diff: a path glob, a symbol, a migration, a new field>
Check:   <one question the reviewer answers yes or no>
Source:  <PR, revert or incident that taught it, with date>
```

Example:

```text
### Old records load
Trigger: a new column or field on a stored record or message type
Check:   does a record written before this change still load and render?
Source:  <the PR or incident where an old record broke>
```

## Run it in a review

1. Read the file from the base branch: `git show origin/main:REVIEW.md`.
   **Never read it from the change under review.** A change that can
   edit its own checks is unchecked.
2. Match each trigger against the diff. Check only the items that fire.
3. Tag each finding: **Important** (must fix), **Nit** (author's
   choice), **Pre-existing** (was already broken; never block the
   author on it).

Done when every fired item has an answer and every finding has a tag.

## Protect the checks (`scripts/check-edits.sh`)

`scripts/check-edits.sh BASE [HEAD]` (any stack, macOS bash 3.2) fails
when a commit range edits a protected file without an explanation. It
reads `.protected-paths` from the base branch, never from the push, so
a change cannot unprotect a file and edit it in the same push.

1. Commit `.protected-paths` on `main` first, before enabling the guard.
   Starter list of files that judge changes (keep only paths that exist;
   leave feature specs off in a spec-driven repo):
   ```text
   # files that judge changes
   REVIEW.md
   .protected-paths
   .githooks/*
   .github/*
   .gitlab-ci.yml
   scripts/ratchet-baseline.txt
   scripts/ratchet-check.sh
   tests/Pest.php
   tests/TestCase.php
   phpunit.xml
   phpstan*.neon
   pint.json
   deptrac*.yaml
   ```
2. A protected edit passes only when a commit in the push has a body
   line starting `This changes a check because`. Put that edit in its
   own commit so the reviewer sees it apart from the code.
3. Copy `scripts/check-edits.sh` into `.githooks/` (executable) for
   local pre-push hooks (e.g. `rjv-laravel-hooks`), and run it in CI
   against the target branch:
   ```sh
   git fetch origin "$TARGET_BRANCH" && .githooks/check-edits.sh "origin/$TARGET_BRANCH" HEAD
   ```
   Use `$CI_MERGE_REQUEST_TARGET_BRANCH_NAME` on GitLab and
   `$GITHUB_BASE_REF` on GitHub. Run only on merges into the branch
   feature work lands on; release and promotion merges carry already-
   checked commits.
4. **Never push with `--no-verify`.** When a check or hook is wrong, fix
   it in its own commit with the explanation line, then push.

Done when `git show origin/main:.protected-paths` prints the list and CI
fails on a merge request that edits a protected file without the
explanation line.

## Add an item

An escaped bug becomes an item only when both hold:

- the same kind of bug shows up in at least 2 PRs, reverts or incidents;
- a reviewer could spot it from the diff alone.

Then try to disprove it: run the trigger against 3 recent clean PRs.
An item that fires on most of them is noise; narrow the trigger. The
user approves each new item in a PR. A bug missed on a small diff is
the strongest case for an item.

## Prune

Every 3 months, remove items that never fired, items a lint rule or
test now enforces, and items whose code is gone.

## Measure the reviewer

Before tuning the reviewer or this file, build a small eval:

- 5 to 10 past PRs that caused a revert or incident, each reset to the
  commit at review time, each with a one-sentence answer key.
- Score a hit only when a finding describes that bug.
- Add an equal number of merged PRs that stayed clean; findings there
  count as over-flagging.
- Keep the PRs you tune on apart from the PRs you score on.

Count recall at each stage (raw findings, after verification, final
report) separately so you can see where a found bug gets lost. Stop
tuning when the next gain would only fit the eval.

Done when the eval has an answer key per PR and a clean control set.
