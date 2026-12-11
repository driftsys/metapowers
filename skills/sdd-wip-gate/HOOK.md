---
schema: 1
name: sdd-wip-gate
description: Deny the shell command that opens a pull request or a merge request while the branch adds ungardened working memory under docs/wip/.
events:
  pre-tool:
    matcher: { claude: Bash, copilot: bash }
    run: wip-gate-hook.sh
    timeout: 10
metadata:
  version: 0.2.4
---

## pre-tool

Runs `wip-gate-hook.sh` before each shell command. The script denies a command
that contains `gh pr create` or `glab mr create`, or the `new` alias of either,
when the branch adds a file under `docs/wip/` at the repository root other than
`.gitkeep` or `README.md`. The branch's files are those added between its merge
base with `origin/HEAD` and `HEAD`; files already on the default branch do not
count. The denial lists the files and names the `sdd-gardening` skill. The
script prints nothing for every other command, outside a git repository, when
`origin/HEAD` is not set, and when `docs/wip/` is gitignored.
