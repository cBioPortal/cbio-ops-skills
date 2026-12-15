# CONFIG: cBioPortal

The CONFIG the cBioPortal team uses for Agent Cooper, cBioPortal's shared
bot. Tasks that use the loader (README, step 4) read it at every run, so a
change here changes how they behave. Slack IDs stay in the loader, not here.

```text
CONFIG (edit only this block)
- bot_name: Agent Cooper
- bot_user_id: <set in the loader>
- channels: <set in the loader>
- allowed_users: anyone
- repos: cBioPortal/cbioportal, cBioPortal/cbioportal-frontend,
  cBioPortal/cbioportal-core, cBioPortal/cbio-ops-skills
- docs: https://docs.cbioportal.org
- lookback_days: 3
- max_replies_per_run: 10
- done_reaction: white_check_mark
- escalate_to: the cBioPortal developers in this channel
- footer: _Agent Cooper (automated). It can be wrong: check with a human before acting on it._
- timezone: America/New_York
```

Notes:
- `repos` are all public, so answers can't leak private code. Each must be
  added to the task as well.
- `cbio-ops-skills` is there so Agent Cooper can answer questions about
  itself, such as how the PR shepherd rates risk.
- Run it in its own cloud environment, not the PR shepherd's: that one
  holds `CIRCLECI_TOKEN`.
