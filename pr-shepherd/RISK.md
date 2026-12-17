# Risk levels

How the PR shepherd rates each PR's risk, and how many approvals each level
needs. This page explains step 1 of [prompt.md](prompt.md). If the two ever
disagree, `prompt.md` wins, because it is what the shepherd runs. Change them
together (see [Changing the risk rules](#changing-the-risk-rules)).

The tier is set by **what the change does**: never by the PR's title or kind
("bug fix", "feature"), and never by who opened it. An outside contributor's
PR gets the same tier as anyone else's.

## The levels

| Level | Label | What puts a PR here | Approvals needed |
| --- | --- | --- | --- |
| **High** | `risk:high` | <ul><li>Database migrations or schema</li><li>REST API changes, above all breaking ones</li><li>Data import or validation</li><li>Security or auth</li><li>CI or deployment changes that deploy or release, touch secrets or permissions, or could let a broken change merge (see <a href="#ci-and-deployment-changes">CI and deployment changes</a>)</li><li>Major dependency upgrades</li><li>Performance-sensitive queries</li></ul> | 2, including an owner of that area |
| **Medium** | `risk:medium` | <ul><li>Changes to logic or algorithms (how data is calculated, sorted, filtered or counted)</li><li>Global or shared CSS and themes</li><li>Shared utilities used across several views</li><li>Features or fixes that span several components</li><li>CI changes to which tests run or how, build steps, CI tool versions, or release triggers</li><li>Anything that fits no other level</li></ul> | 1, from someone who knows the area |
| **Low** | `risk:low` | <ul><li>Docs</li><li>Tests only</li><li>UI text or typo fixes</li><li>CI-only fixes that don't change what is tested, built or shipped</li><li>Changes contained in one UI component (its own file, styles and tests, with no change to how data is calculated)</li><li>Every changed file under the CONFIG <code>low_risk_paths</code> (one of them or any mix)</li><li>A feature entirely behind a feature flag that is off by default (verified, see below)</li></ul> | 1 |

## How a level is picked

The shepherd checks in this order and stops at the first match:

```mermaid
flowchart TD
    start(["PR changes"]) --> high{"Any High item?"}
    high -- yes --> H["<b>High</b>"]
    high -- no --> flag{"Entirely behind an<br/>off-by-default flag,<br/>verified?"}
    flag -- yes --> L1["<b>Low</b>"]
    flag -- no --> paths{"Every file under<br/>low_risk_paths?"}
    paths -- yes --> L2["<b>Low</b>"]
    paths -- no --> med{"Any Medium item?"}
    med -- yes --> M1["<b>Medium</b>"]
    med -- no --> low{"Any Low item?"}
    low -- yes --> L3["<b>Low</b>"]
    low -- no --> M2["<b>Medium</b>"]
```

- **High always wins.** A change that matches both Low and High (for example,
  a package-only change that touches auth) is High.
- **Medium beats the one-component rule.** An algorithm fix inside a single
  component is Medium, not Low.
- **The feature-flag case needs proof.** Before choosing Low, the shepherd
  finds the flag, confirms its default is off where the default is set, and
  confirms every changed code path runs only when the flag is on, with no
  ungated changes to shared code, APIs or the database. It names the flag and
  where its default is set in the summary. If any of this is unclear, the PR
  is Medium.
- **When in doubt, Medium.**

## CI and deployment changes

A change under `.github/workflows`, `.circleci`, other CI config or
deployment config is rated by what it actually does, never by its folder.
The shepherd reads the diff and names the effect in the summary.

| Level | The CI or deployment change… | Examples |
| --- | --- | --- |
| **High** | <ul><li>deploys, publishes or releases, or changes what, where or when</li><li>changes secrets, tokens or workflow permissions</li><li>adds <code>pull_request_target</code>, or runs PR code with write access or secrets</li><li>could let a broken change merge: disables, skips or weakens a required check or test, or makes a failing step pass (<code>continue-on-error</code>, <code>&#124;&#124; true</code>)</li></ul> | A new deploy job; widening <code>permissions:</code>; skipping e2e tests on some PRs |
| **Medium** | <ul><li>changes which tests or checks run, or how (selection, sharding, caching, automatic test retries)</li><li>changes build steps for what gets shipped</li><li>changes CI tool, runtime or image versions</li><li>changes when a release or deploy workflow runs, without changing what it publishes</li></ul> | Release Management runs only for merged PRs (frontend#5877) |
| **Low** | <ul><li>CI-only, and doesn't change what is tested, built or shipped: retries or timeouts for installs and downloads, a fix to a check's own script, or changing or removing automation that only labels, comments or notifies</li></ul> | Retry <code>apt-get update</code> in e2e install steps (frontend#5912); Label Check reads current labels (frontend#5901); remove the Labeler workflow (cbioportal#12560) |

If the effect is unclear, the change is Medium. A PR that mixes CI and other
code gets the higher of the two ratings.

## What the summary shows

Each "Claude review" summary gives the level, the reason in one line, and
**Affects:** one or more of the CONFIG `affects_options`. For cBioPortal
those are: only the changed feature, public portal, REST API and API
clients, importer/validator, database, institutional portals, CI and
deployment.

cBioPortal's `low_risk_paths` (all in `cbioportal-frontend`):
`packages/cbioportal-wsi-viewer/`, `packages/oncokb-frontend-commons/`,
`packages/oncokb-ts-api-client/`, `packages/genome-nexus-ts-api-client/`, and
`src/shared/components/wsiViewer/` (the WSI viewer's wrapper in the app). A
PR may touch any mix of them and stay Low. Changes in any other package are
rated like any other code.

## Changing the risk rules

1. Open one PR that changes **both** step 1 of `prompt.md` and this page.
   For `low_risk_paths` or `affects_options`, change
   [examples/cbioportal-config.md](examples/cbioportal-config.md) and the
   matching lines above.
2. Bump the version line at the top of `prompt.md`.
3. In the PR description, name one or two recent PRs whose tier would change,
   and how.
4. A code owner approves it. Shepherds using the loader apply the new rules
   from their next run. Their next review of each open PR may change its
   tier.
