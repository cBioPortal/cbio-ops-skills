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
- all_prs: false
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
- `all_prs` is off: only PRs created on or after `start_date` are
  shepherded, plus `extra_prs` and PRs where `agent-cooper-bot` is a
  requested reviewer. Turn it on to cover every open PR; update pr-board's
  `createdSince` at the same time so the board shows the same PRs.
- `extra_prs` brings older PRs in a few at a time. The first batch
  (2026-12-15) is the five oldest open, non-draft PRs in each repository.
  Add the next oldest when these are done; leaving finished ones in the
  list is harmless, since closed and merged PRs are skipped.
- `reviewer_login` lets anyone who can request reviewers bring in a PR of
  any age: request a review from `agent-cooper-bot`, and the next sweep
  picks it up. pr-board still filters by `createdSince`, so older requested
  PRs may not show there. If you run the shepherd as yourself, override it
  in your loader with your own login, or `none`.
- With `reviewer_login` set, every open, non-draft PR the bot has reviewed
  stays in scope. Raising `start_date` or removing a PR from `extra_prs`
  doesn't stop it; only the `no-claude` label does.
- `max_requests_per_run` keeps a burst of review requests from crowding out
  new PRs. Requests over the limit wait for the next sweep, oldest first.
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
