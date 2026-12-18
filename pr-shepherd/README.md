# PR shepherd

A Claude Code [scheduled task](https://code.claude.com/docs/en/routines.md)
that looks after open pull requests. Once an hour it:

- reviews new PRs and new commits, with `[Blocking]`, `[Suggestion]` and
  `[Pre-existing]` inline comments: small fixes as one-click GitHub
  suggestions, complex ones described in words
- rates risk (`risk:low`, `risk:medium`, `risk:high`, see
  [RISK.md](RISK.md)) and adds a changelog label
- re-runs flaky CI up to 2 times, and diagnoses real failures
- opens a `(Routine fix)` PR when the default branch itself is broken
- replies to reviewers' comments
- labels a PR `ready-for-human-review` when it is green, every `[Blocking]`
  thread is resolved, and every `[Suggestion]` has been applied, resolved or
  answered by the author, and optionally posts to Slack

It keeps one "Claude review" comment per PR, edited in place, with a hidden
`claude-state` block that tools such as a PR dashboard can read.

It runs on a Claude subscription seat (Pro, Max, Team or Enterprise) and acts
as the GitHub account connected to that seat: your own, or a shared bot
account (see [Running it as a shared bot](#running-it-as-a-shared-bot)). You
don't need an API key.

## How it works

One hourly sweep takes each new PR from its first review to ready for a human:

```mermaid
flowchart TD
    prs["<b>Open PRs</b><br/>created on or after start_date,<br/>or review requested from the shepherd"]
    sweep["<b>Hourly sweep</b><br/>every repo in CONFIG, on your schedule"]
    review["<b>Review</b><br/>new PRs, new commits"]
    ci["<b>CI checks</b><br/>re-run, fix, or diagnose"]
    comments["<b>Human comments</b><br/>reply"]
    check["<b>Ready check</b><br/>description complete, CI green,<br/>suggestions answered, reviewers answered"]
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
  re-runs CI. It never pushes to them, with two exceptions you turn on in
  CONFIG: with `rebase_behind` set, it may rebase a PR that is far behind
  its base, using GitHub's Update branch (never on drafts, approved PRs, or
  forks that don't allow maintainer edits); with `fix_requests` on, it
  pushes a change that someone with write access asked for (see
  [Asking for a fix](#asking-for-a-fix)).
- It pushes only to its own `claude/*` branches for `(Routine fix)` PRs,
  with commits starting `fix(claude):`.
- Every GitHub comment starts with a signature line naming whose shepherd it
  is.
- Anyone can opt a PR out with the `no-claude` label, even one with a
  review request.

## Requesting a review

With `reviewer_login` set in CONFIG, you can ask for a review of any open PR,
including one created before `start_date`: add that account under
**Reviewers** on the PR. The next sweep reviews it and keeps following it
until it is closed or merged. Each sweep answers up to
`max_requests_per_run` requests, oldest first; the rest wait for the next one.

- **To ask again,** use the re-request button next to the reviewer's name.
  It works without new commits.
- **Drafts** get one review per request, but no CI re-runs and no
  `ready-for-human-review`. Full shepherding starts when the PR leaves draft.
- **Who can ask:** requesting a reviewer needs write access to the
  repository, so a maintainer has to do it for outside contributors.
- **To stop it,** add `no-claude`. Removing the reviewer only works before
  the first review, and raising `start_date` or editing `extra_prs` doesn't
  stop a PR that already has a review.
- **If the request stays pending** after a review, submitting it failed. The
  findings are in the summary comment, and later sweeps retry only the
  submission, not the review. If a review was cut off twice, the summary says
  so: remove and re-add the reviewer to try again.

## Asking for a fix

With `fix_requests: true`, a maintainer can get a small change made on a
contributor's PR without waiting for the contributor:

1. Comment on the PR, mentioning the bot: `@agent-cooper-bot rename
   fetchData to fetchStudies in this file and add a null check for study`.
   Only people with write access to the repository can ask; the bot checks
   each requester's permission and ignores everyone else.
2. At the next sweep, the bot pushes one commit (`fix(claude): …
   (requested by @you)`) to the PR's branch and replies "Done in <sha>".
   It declines, with a reply, when the request is large or unclear, the
   PR is a draft or has auto-merge on, the fork doesn't allow maintainer
   edits (it posts a suggestion instead), or the change would touch
   `.github/`.
3. Review the final diff, approve it, and click **Enable auto-merge**.
   GitHub merges as soon as the required checks pass. The bot never
   merges.

Repository settings for this (an admin sets them once):

- **Allow auto-merge** (Settings > General > Pull Requests), or the
  Enable auto-merge button doesn't appear.
- Recommended: **Dismiss stale pull request approvals when new commits are
  pushed** in the branch ruleset. Without it, an approval given before a
  later push still counts, and auto-merge would merge commits nobody
  approved. The bot already refuses to push while auto-merge is on, but
  the contributor can still push.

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
   3. In the same environment's network access (in Claude: Settings >
      Cloud environments > Network access), allow these domains.
      Without them Claude can't call the CircleCI API, re-run jobs, or
      read job logs:
      - `circleci.com`
      - `output.circle-artifacts.com`
      - `circle-production-action-output.s3.amazonaws.com`

   Keep the token only in the environment settings, never in the prompt,
   a repository, or this repo.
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
   in this repository. The cBioPortal CONFIG runs as the Agent Cooper bot,
   so to run it as yourself, also override `signature: none` (or your own
   line) and `reviewer_login` (your own login, or `none`) in the loader. To
   use your own repositories instead of cBioPortal's, point the loader at
   your own CONFIG file, or list every CONFIG key in it.

Whatever is merged here runs in every task that loads it, with that task
owner's GitHub account, CircleCI token and Slack. That is why every change
needs a code owner's approval (see [CODEOWNERS](../.github/CODEOWNERS)).

#### 3b. Paste your own copy

1. Copy the prompt from [prompt.md](prompt.md) into the task, and add
   `cBioPortal/cbio-ops-skills` (or your fork) to the task's repositories:
   the prompt reads its risk rules from `pr-shepherd/RISK.md` there.
2. Edit only the CONFIG block at the top:
   - `repos`: your repositories
   - `owner_name`: your name, for the signature line
   - `start_date`: today, so older PRs are left alone
   - `reviewer_login`: the GitHub login the task acts as, to let people
     request its review, or `none`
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
4. If `reviewer_login` is set, request its review on a PR opened before
   `start_date` and click **Run now**. The PR should get a summary comment
   and a submitted review, and the pending request should clear. A second
   **Run now** should do nothing on it.

## Running it as a shared bot

To let several people manage one shepherd, run it from a shared account
instead of a person's:

1. Create a GitHub account for the bot, add it to your organization, and give
   it write access to each repository (branches, PRs, labels, re-running
   Actions).
2. Create a Claude account for the bot, connect the bot's GitHub account to
   it, and create the task there. Everyone who signs in to it can manage the
   task, and every run counts against that seat's usage.
3. Optional: connect Slack as the bot, so notifications come from it.
4. In CONFIG, set `owner_name` to the bot's name and `signature` to its
   own line, so comments don't read as a person's. Set `reviewer_login` to
   the bot's GitHub login so people can request its review.
5. If a person's shepherd ran on these repositories before, put its
   signature in `previous_signatures`. The bot can't edit that account's
   summaries, so each PR keeps the old summary and gets a new one from the
   bot, which carries the history over.
6. Turn the old task off before the bot's first run.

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
rated, change only [RISK.md](RISK.md#changing-the-risk-rules): the prompt
reads it at every run.
