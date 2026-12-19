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

# Only the working memory that this branch adds counts: files under docs/wip/
# that are still in HEAD and were added by a commit that no remote-tracking
# branch holds, except the remote copies of this branch itself. Files that
# another branch already holds (the default branch, a develop branch, a newer
# upstream) are reported by wip-gate.sh in CI, not here. A file that a merge
# commit adds itself counts; a file that a merge brings in from its other
# parent does not (`--cc`). The script allows the command when the repository
# has no remote-tracking branch. The boundary commits of a shallow clone are
# left out, because they show every file as added. Commits that exist only on
# a local branch that was never pushed count as this branch's work; on the
# default branch, that is every commit that is not on a remote-tracking
# branch, and without origin/HEAD it includes the commits of origin/main
# itself. Placeholder files do not count,
# and a gitignored docs/wip/ is never committed. `core.quotePath=true` keeps
# the output ASCII, so the reason is valid JSON.
top=$(git rev-parse --show-toplevel 2>/dev/null) && cd -- "$top" || exit 0
[ -n "$(git for-each-ref --count=1 refs/remotes/)" ] || exit 0
# The remote copies of this branch are <remote>/<branch>, matched exactly: a
# pattern such as */<branch> would also match <remote>/team/<branch>.
set --
branch=$(git symbolic-ref -q --short HEAD 2>/dev/null) &&
  for remote in $(git remote); do
    set -- "$@" --exclude="$remote/$branch"
  done
shallow=$(git rev-parse --git-path shallow)
boundary=$(cat -- "$shallow" 2>/dev/null)
# shellcheck disable=SC2086 # $boundary is a list of commit ids
added=$(git -c core.quotePath=true log --no-renames --cc --diff-filter=A \
  --name-only --format= HEAD --not "$@" --remotes $boundary \
  -- docs/wip/ 2>/dev/null) || exit 0
tracked=$(git -c core.quotePath=true ls-tree -r --name-only HEAD -- docs/wip/ |
  ADDED="$added" awk 'BEGIN { n = split(ENVIRON["ADDED"], a, "\n"); for (i = 1; i <= n; i++) s[a[i]] = 1 } ($0 in s)' |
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
