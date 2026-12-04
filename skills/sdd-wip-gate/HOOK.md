---
schema: 1
name: sdd-wip-gate
description: Deny the shell command that opens a pull request or a merge request while tracked docs/wip/ still holds ungardened working memory.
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
when git tracks a file under `docs/wip/` at the repository root other than
`.gitkeep` or `README.md`. The denial lists the files and names the
`sdd-gardening` skill. The script prints nothing for every other
command, outside a git repository, and when `docs/wip/` is gitignored.
