# cbio-ops-skills

Claude setups the cBioPortal team uses for day-to-day engineering operations,
written so anyone can reuse them on their own repositories.

| Skill | What it does |
| --- | --- |
| [pr-shepherd](pr-shepherd/) | An hourly Claude Code scheduled task that reviews PRs, rates risk, handles flaky CI, replies to reviewers, and flags PRs ready for human review. |
| [mention-responder](mention-responder/) | An hourly Claude Code scheduled task that answers the questions people @mention a Slack account with, in the thread, without acting or leaking credentials. |

Each folder has a README with setup steps, and nothing in this repository is
specific to one person's account. Put your own values (names, Slack channel
IDs) in your copy of the prompt, never in this repository.

## Contributing

Open a PR. If you tuned a prompt on your own repositories and it worked
better, we'd like to hear what changed.

## License

[Apache-2.0](LICENSE), the same as cBioPortal.
