#!/usr/bin/env bash
# Create (or update) the labels the PR shepherd uses, in each repository given.
# Usage: ./create-labels.sh owner/repo [owner/repo ...]
# Needs the GitHub CLI (gh), logged in with permission to manage labels.
set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "Usage: $0 owner/repo [owner/repo ...]" >&2
  exit 1
fi

# name|color|description
LABELS=(
  "ready-for-human-review|0e8a16|Claude: all checks pass, ready for a human reviewer"
  "no-claude|cccccc|Opt this PR out of the Claude PR shepherd"
  "ci-failing|d93f0b|Claude: CI fails because of this PR"
  "risk:low|c2e0c6|Claude risk rating: low"
  "risk:medium|fbca04|Claude risk rating: medium"
  "risk:high|b60205|Claude risk rating: high"
)

for repo in "$@"; do
  echo "== $repo"
  for entry in "${LABELS[@]}"; do
    IFS='|' read -r name color desc <<<"$entry"
    gh label create "$name" --repo "$repo" --color "$color" --description "$desc" --force
  done
done
