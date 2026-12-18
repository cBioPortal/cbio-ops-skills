# CONFIG: cBioPortal

The live CONFIG for the cBioPortal team. Tasks that use the loader (README,
step 3a) read it at every run, so a change here changes how they behave.
The CONFIG block we use for `cBioPortal/cbioportal-frontend` and
`cBioPortal/cbioportal`. It runs as Agent Cooper, cBioPortal's shared bot
(GitHub account `agent-cooper-bot`). The Slack channel ID stays in the
loader, not here. To run it as yourself instead, override `owner_name` and
`signature` in your loader.

```text
CONFIG (edit only this block)
- repos: cBioPortal/cbioportal-frontend, cBioPortal/cbioportal
- owner_name: Agent Cooper
- signature: 🤖 *Agent Cooper, cBioPortal's automated PR reviewer.*
- previous_signatures: 🤖 *This message is from *
- start_date: 2026-12-08
- all_prs: true
- extra_prs: cBioPortal/cbioportal-frontend#5448,
  cBioPortal/cbioportal-frontend#5525, cBioPortal/cbioportal-frontend#5688,
  cBioPortal/cbioportal-frontend#5697, cBioPortal/cbioportal-frontend#5698,
  cBioPortal/cbioportal#11977, cBioPortal/cbioportal#11978,
  cBioPortal/cbioportal#12084, cBioPortal/cbioportal#12262,
  cBioPortal/cbioportal#12334
- reviewer_login: agent-cooper-bot
- max_requests_per_run: 5
- rebase_behind: 50
- max_rebases_per_run: 10
- require_linked_issue: false
- fix_requests: true
- slack_channel: <your channel ID, or none>
- product_team: cBioPortal/product
- product_team_fallback: none
- low_risk_paths: packages/cbioportal-wsi-viewer/,
  packages/oncokb-frontend-commons/, packages/oncokb-ts-api-client/,
  packages/genome-nexus-ts-api-client/, src/shared/components/wsiViewer/
- affects_options: only the changed feature, public portal, REST API and API
  clients, importer/validator, database, institutional portals, CI and
  deployment
- category_labels: feature, enhancement, bug, performance, style tweak,
  documentation, cleanup, refactoring, test, devops, chore, dependencies,
  deprecation, importer, validator
- extra_labels: security, includes db changes, external api, api,
  breaking-api
- forbidden_labels: revert, skip-changelog
- timezone: America/New_York
```

Notes:
- `all_prs` is on (since 2026-12-17): every open, non-draft PR in both
  repositories is shepherded, whatever its creation date, so `start_date`
  is ignored. pr-board's `createdSince` is `null` to match. To go back,
  set `all_prs: false`; PRs the bot has already reviewed stay in scope (see
  `reviewer_login` below).
- `extra_prs` was the first step towards `all_prs` (2026-12-15): the five
  oldest open, non-draft PRs in each repository. With `all_prs` on it has no
  effect; it is kept in case `all_prs` is turned off again.
- `reviewer_login` lets anyone who can request reviewers bring in a PR of
  any age: request a review from `agent-cooper-bot`, and the next sweep
  picks it up. pr-board still filters by `createdSince`, so older requested
  PRs may not show there when `createdSince` is set. If you run the shepherd as yourself, override it
  in your loader with your own login, or `none`.
- With `reviewer_login` set, every open, non-draft PR the bot has reviewed
  stays in scope. Raising `start_date` or removing a PR from `extra_prs`
  doesn't stop it; only the `no-claude` label does.
- `max_requests_per_run` keeps a burst of review requests from crowding out
  new PRs. Requests over the limit wait for the next sweep, oldest first.
- `require_linked_issue` is false (since 2026-12-17): people were opening
  issues after their PR only to satisfy the check. A linked issue still
  shows in the summary, but the PR's description is what counts: the
  problem, how to reproduce a bug, and before and after screenshots for UI
  changes.
- `fix_requests` is on (since 2026-12-18): anyone with write access can
  comment `@agent-cooper-bot <small change>` on a PR, and the next sweep
  pushes that change to the contributor's branch. To merge, approve the
  final commit and enable auto-merge; GitHub merges when the required
  checks pass. The bot never merges. Both repositories need "Allow
  auto-merge" turned on (Settings > General).
- `rebase_behind` is 50: a PR more than 50 commits behind its base gets
  rebased with GitHub's Update branch, at most 10 per sweep since each
  rebase restarts the PR's CI (including CircleCI). On 2026-12-17, 31 of 99
  open PRs were over 50 behind (the most about 300), and 4 of them had
  conflicts, so their authors are asked to rebase instead.
- `previous_signatures` matches the personal signatures used before the
  move to Agent Cooper (2026-12-14), so the bot picks up those reviews
  instead of treating them as human comments.
- Both repositories run CircleCI tests alongside GitHub Actions. To let
  Claude re-run them, add a token as `CIRCLECI_TOKEN` in the task's
  environment (see the README, setup step 6).
- `low_risk_paths` only apply to `cbioportal-frontend`, where those packages
  live. `src/shared/components/wsiViewer/` is the WSI viewer's wrapper in
  the app, so a change to the viewer package and its wrapper together is
  Low. Changes in any other package are rated like any other code.
- `importer`, `validator`, `api` and `breaking-api` exist only in
  `cbioportal`. The prompt adds only labels that exist in a repository, so
  one list covers both repositories.
- The category labels follow the release-drafter categories of both
  repositories.
