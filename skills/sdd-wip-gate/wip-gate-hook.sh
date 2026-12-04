#!/bin/sh
# Pre-tool hook: deny the shell command that opens a pull request or a merge
# request while tracked docs/wip/ still holds ungardened working memory.
#
# Input: the tool-call JSON of the client on stdin. UPSKILL_CLIENT is `claude`
# or `copilot` and selects the output format. The script prints nothing and
# exits 0 when it has no objection.

input=$(cat)

# Match on the raw payload so that the script needs no JSON parser. A command
# that only mentions one of these strings is also matched.
printf '%s' "$input" |
  grep -Eq '(gh[[:space:]]+pr[[:space:]]+create|glab[[:space:]]+mr[[:space:]]+create)' ||
  exit 0

if [ "${UPSKILL_CLIENT:-}" = copilot ] && [ -n "${COPILOT_PROJECT_DIR:-}" ]; then
  cd -- "$COPILOT_PROJECT_DIR" 2>/dev/null || exit 0
fi

# Same check as wip-gate.sh of the sdd-working-memory-lifecycle rule:
# placeholder files do not count, and a gitignored docs/wip/ lists nothing.
tracked=$(git ls-files docs/wip/ 2>/dev/null | grep -vE '/(\.gitkeep|README\.md)$')
[ -n "$tracked" ] || exit 0

files=$(printf '%s\n' "$tracked" | head -n 20 |
  tr '\001-\037' ' ' | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr '\n' ' ')
reason="WIP gate: docs/wip/ holds ungardened working memory ( ${files}). Run the sdd-gardening skill and commit its result, then run this command again. If the user says to skip gardening, ask the user to run this command."

if [ "${UPSKILL_CLIENT:-}" = copilot ]; then
  printf '{"permissionDecision":"deny","permissionDecisionReason":"%s"}\n' "$reason"
else
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$reason"
fi
