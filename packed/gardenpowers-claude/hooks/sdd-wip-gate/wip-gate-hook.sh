#!/bin/sh
# Pre-tool hook: deny the shell command that opens a pull request or a merge
# request while tracked docs/wip/ still holds ungardened working memory.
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

# Same check as wip-gate.sh of the sdd-working-memory-lifecycle rule:
# placeholder files do not count, and a gitignored docs/wip/ lists nothing.
# `:(top)` makes the check apply from any directory of the repository.
# `core.quotePath=true` keeps the output ASCII, so the reason is valid JSON.
tracked=$(git -c core.quotePath=true ls-files --full-name ':(top)docs/wip/' 2>/dev/null |
  grep -vE '/(\.gitkeep|README\.md)$')
[ -n "$tracked" ] || exit 0

files=$(printf '%s\n' "$tracked" |
  sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' |
  awk 'NR>1{printf ", "} {printf "%s",$0}')
reason="WIP gate: docs/wip/ holds ungardened working memory: ${files}. Run the sdd-gardening skill and commit its result, then run this command again. If the user says to skip gardening, ask the user to run this command."

if [ "${UPSKILL_CLIENT:-}" = copilot ]; then
  printf '{"permissionDecision":"deny","permissionDecisionReason":"%s"}\n' "$reason"
else
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$reason"
fi
exit 0
