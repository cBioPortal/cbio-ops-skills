# PR shepherd

A Claude Code [scheduled task](https://code.claude.com/docs/en/routines.md)
that looks after open pull requests. Once an hour it:

- reviews new PRs and new commits, with `[Blocking]`, `[Suggestion]` and
  `[Pre-existing]` inline comments
- rates risk (`risk:low`, `risk:medium`, `risk:high`, see
  [RISK.md](RISK.md)) and adds a changelog label
- re-runs flaky CI up to 2 times, and diagnoses real failures
- opens a `(Routine fix)` PR when the default branch itself is broken
- replies to reviewers' comments
- labels a PR `ready-for-human-review` when it is green, and optionally
  posts to Slack

It keeps one "Claude review" comment per PR, edited in place, with a hidden
`claude-state` block that tools such as a PR dashboard can read.

It runs on your own Claude subscription seat (Pro, Max, Team or Enterprise)
and acts as your GitHub account. You don't need an API key.

## How it works

One hourly sweep takes each new PR from its first review to ready for a human:

```mermaid
flowchart TD
    prs["<b>Open PRs</b><br/>created on or after start_date, any branch or fork"]
    sweep["<b>Hourly sweep</b><br/>every repo in CONFIG, on your schedule"]
    review["<b>Review</b><br/>new PRs, new commits"]
    ci["<b>CI checks</b><br/>re-run, fix, or diagnose"]
    comments["<b>Human comments</b><br/>reply"]
    check["<b>Ready check</b><br/>issue linked, CI green, all answered"]
    notyet["<b>Not yet</b><br/>left for the next sweep"]
    ready["<b>Ready</b><br/>label + optional Slack post"]
    human["<b>Human review</b><br/>approve and merge"]

    prs --> sweep
    sweep --> review & ci & comments
    review & ci & comments --> check
    check -- not ready --> notyet
    check -- ready --> ready
    notyet -. next hour .-> sweep
    ready --> human
```

## Safety

- It never approves, merges, enables auto-merge, or force-pushes.
- On other people's PRs, including forks, it only comments, labels and
  re-runs CI. It never pushes to them.
- It pushes only to its own `claude/*` branches for `(Routine fix)` PRs,
  with commits starting `fix(claude):`.
- Every GitHub comment starts with a signature line naming whose Claude it
  is.
- Anyone can opt a PR out with the `no-claude` label.

## Setup

### 1. Prepare (once)

1. In Claude ([claude.ai](https://claude.ai)), connect GitHub and install the
   Claude GitHub App on each repository you want shepherded.
2. Optional: connect Slack as a connector and join the channel you want
   notifications in. Find the channel ID under the channel's details
   (it looks like `C0123456789`).
3. On a Team or Enterprise plan, an org Owner must turn on Scheduled tasks:
   Organization settings > Capabilities > Remote sessions.
4. Create the labels the shepherd uses, in each repository:

   ```sh
   ./scripts/create-labels.sh owner/repo-a owner/repo-b
   ```

   It creates `ready-for-human-review`, `no-claude`, `ci-failing`,
   `risk:low`, `risk:medium` and `risk:high`. Re-running it is safe.
5. Make sure your GitHub account can create branches and open PRs in each
   repository (needed for `(Routine fix)` PRs), and can re-run Actions jobs.
6. If your repositories run CircleCI: GitHub credentials can't re-run
   CircleCI jobs, so the task needs its own CircleCI token.
   1. In CircleCI, create a personal API token: User settings > Personal
      API Tokens. It acts as your CircleCI account.
   2. In the cloud environment the task runs in, add it as the environment
      variable `CIRCLECI_TOKEN`. The prompt looks for that exact name; if
      it isn't set, Claude skips CircleCI re-runs and diagnoses instead.

   Keep the token only in the environment settings, never in the prompt,
   a repository, or this repo. If re-runs fail with network errors, check
   that the environment's network access allows `circleci.com`.
7. Tell your team that Claude will comment under your account, signed, and
   that `no-claude` opts a PR out.
8. Optional: add a `REVIEW.md` or `CLAUDE.md` with your team's conventions
   to each repository. The review follows them.

### 2. Create the task

At [claude.ai/code/routines](https://claude.ai/code/routines), create a
scheduled task:

| Setting | Value |
| --- | --- |
| Name | PR sweep (any name) |
| Repositories | every repository in your CONFIG `repos` |
| Trigger | Schedule, custom cron, for example `CRON_TZ=America/New_York 7 9-18 * * 1-5` (hourly, 9 AM to 6 PM, weekdays) |
| Connectors | Slack only, or none |
| Environment | the default, or one with `CIRCLECI_TOKEN` set (setup step 6) |

### 3. Paste and configure the prompt

There are two ways to give the task its prompt. Use **3a** to stay in sync
with this repository, or **3b** for your own copy that changes only when you
change it.

#### 3a. Load the prompt from this repository (stays in sync)

The task reads the prompt and the shared CONFIG from this repository at the
start of every run, so a change merged here takes effect at the next run.

1. Install the Claude GitHub App on `cBioPortal/cbio-ops-skills` as well,
   and add the repository to the task's repositories.
2. Paste this loader as the task's prompt, with your own values:

   ```text
   Read pr-shepherd/prompt.md in the cBioPortal/cbio-ops-skills clone and
   follow the prompt inside its code block exactly. Use the CONFIG from
   pr-shepherd/examples/cbioportal-config.md, with these overrides:
   - owner_name: <your name>
   - slack_channel: <your Slack channel ID, or none>
   If either file can't be read, stop and say so. In the run's final
   summary only (never on GitHub or Slack), say which cbio-ops-skills
   commit you used.
   ```

   Keep personal values (your name, Slack channel ID) in the loader, never
   in this repository. To use your own repositories instead of cBioPortal's,
   point the loader at your own CONFIG file, or list every CONFIG key in it.

Whatever is merged here runs in every task that loads it, with that task
owner's GitHub account, CircleCI token and Slack. That is why every change
needs a code owner's approval (see [CODEOWNERS](../.github/CODEOWNERS)).

#### 3b. Paste your own copy

1. Copy the prompt from [prompt.md](prompt.md) into the task.
2. Edit only the CONFIG block at the top:
   - `repos`: your repositories
   - `owner_name`: your name, for the signature line
   - `start_date`: today, so older PRs are left alone
   - `slack_channel`: your channel ID, or `none`
   - the rest as needed. See
     [examples/cbioportal-config.md](examples/cbioportal-config.md) for a
     filled-in example.

#### Before you switch

Do one **Run now** on a test PR and check that the "Claude review" comment
and its `claude-state` block look right.

### 4. Try it

1. Open a small test PR (from a fork, if you can), then click **Run now** on
   the task. It should post a "Claude review" comment that starts with the
   signature line.
2. In the run transcript, check that it re-runs a failed job, replies to a
   test comment, and adds `ready-for-human-review` (and posts to Slack, if
   set) once the PR is green.
3. Check that a PR opened before `start_date` was left alone.

## Known limits

- **Up to an hour to a first review.** New PRs wait for the next sweep. PRs
  opened outside the schedule are reviewed at the next run.
- **Authors apply every fix.** On other people's PRs Claude only comments
  fixes, so a PR moves forward only when its author pushes.
- **The re-run cap is read from GitHub.** Each run starts fresh, so the
  2-re-run limit uses the job's run attempt number, not memory.
- **Re-running CI needs permission.** GitHub Actions re-runs use your GitHub
  access; CircleCI re-runs need the CircleCI token (setup step 6). If a
  re-run is refused, Claude posts a diagnosis instead.
- **Usage.** Every run counts against your seat's usage. When the limit is
  hit, runs stop until it resets. To use less, run every two hours:
  `CRON_TZ=America/New_York 7 9-17/2 * * 1-5`.
- **Why a schedule and not a `PR opened` trigger.** GitHub event triggers do
  not fire for PRs from forks, which is where most outside contributions
  come from. The hourly sweep covers every PR.

## Changing the prompt

Open a PR in this repository. Tasks using the loader (3a) pick up the change
at their next run after it is merged, so say in the PR what behaviour
changes. Keep the format of the `claude-state` and `claude-log` blocks unchanged if
anything reads them. When you change the prompt, bump the version line at the
top of `prompt.md` and say what changed in your PR. To change how risk is
rated, follow [RISK.md](RISK.md#changing-the-risk-rules): the prompt and
that page change together.
