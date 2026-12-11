# CONFIG: cBioPortal

The live CONFIG for the cBioPortal team. Tasks that use the loader (README,
step 3a) read it at every run, so a change here changes how they behave.
The CONFIG block we use for `cBioPortal/cbioportal-frontend` and
`cBioPortal/cbioportal`. Replace `owner_name` and `slack_channel` with your
own values before you use it.

```text
CONFIG (edit only this block)
- repos: cBioPortal/cbioportal-frontend, cBioPortal/cbioportal
- owner_name: Your Name
- start_date: 2026-12-08
- slack_channel: <your channel ID, or none>
- product_team: cBioPortal/product
- product_team_fallback: none
- low_risk_paths: packages/cbioportal-wsi-viewer/,
  packages/oncokb-frontend-commons/, packages/oncokb-ts-api-client/,
  packages/genome-nexus-ts-api-client/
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
- Both repositories run CircleCI tests alongside GitHub Actions. To let
  Claude re-run them, add your own token as `CIRCLECI_TOKEN` in the task's
  environment (see the README, setup step 6).
- `low_risk_paths` only apply to `cbioportal-frontend`, where those packages
  live. Changes in any other package are rated like any other code.
- `importer`, `validator`, `api` and `breaking-api` exist only in
  `cbioportal`. The prompt adds only labels that exist in a repository, so
  one list covers both repositories.
- The category labels follow the release-drafter categories of both
  repositories.
