#!/bin/sh
# Pre-tool hook: deny the shell command that opens a pull request or a merge
# request while the branch adds ungardened working memory under docs/wip/.
#
# Input: the tool-call JSON of the client on stdin. UPSKILL_CLIENT is `claude`
# or `copilot` and selects the output format. The script prints nothing when it
# has no objection. Every path exits 0: Copilot CLI denies the tool call when a
# pre-tool hook exits with another status.

input=$(cat)

# Match on the raw payload so that the script needs no JSON parser. A command
# that only mentions one of these strings is also matched. The pattern accepts
# flags between the program and the subcommand (`gh -R owner/repo pr create`)
# and the `new` alias of `create`.
printf '%s' "$input" |
  grep -Eq '(gh[[:space:]]+([^|;&]*[[:space:]])?pr|glab[[:space:]]+([^|;&]*[[:space:]])?mr)[[:space:]]+(create|new)' ||
  exit 0

if [ "${UPSKILL_CLIENT:-}" = copilot ] && [ -n "${COPILOT_PROJECT_DIR:-}" ]; then
  cd -- "$COPILOT_PROJECT_DIR" 2>/dev/null || exit 0
fi

# Only the working memory that this branch adds counts: files added under
# docs/wip/ between the merge base with the default branch (origin/HEAD) and
# HEAD. Files already on the default branch are reported by wip-gate.sh in CI,
# not here. Without a default branch or a merge base the script allows the
# command. Placeholder files do not count, and a gitignored docs/wip/ is never
# committed. `:(top)` makes the check apply from any directory of the
# repository. `core.quotePath=true` keeps the output ASCII, so the reason is
# valid JSON.
default=$(git symbolic-ref -q refs/remotes/origin/HEAD 2>/dev/null) || exit 0
base=$(git merge-base HEAD "$default" 2>/dev/null) || exit 0
tracked=$(git -c core.quotePath=true diff --name-only --no-renames \
  --diff-filter=A "$base" HEAD -- ':(top)docs/wip/' 2>/dev/null |
  grep -vE '/(\.gitkeep|README\.md)$')
[ -n "$tracked" ] || exit 0

files=$(printf '%s\n' "$tracked" |
  sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' |
  awk 'NR>1{printf ", "} {printf "%s",$0}')
reason="WIP gate: this branch adds ungardened working memory under docs/wip/: ${files}. Run the sdd-gardening skill and commit its result, then run this command again. If the user says to skip gardening, ask the user to run this command."

if [ "${UPSKILL_CLIENT:-}" = copilot ]; then
  printf '{"permissionDecision":"deny","permissionDecisionReason":"%s"}\n' "$reason"
else
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$reason"
fi
exit 0
