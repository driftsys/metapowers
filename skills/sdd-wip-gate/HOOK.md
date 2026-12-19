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
`.gitkeep` or `README.md`. The branch's files are those still in `HEAD` that were
added by a commit that no remote-tracking branch holds, except the remote copies
of the branch itself. Files that another remote branch already holds, such as
the default branch, a `develop` branch or the `upstream` of a fork, do not
count. In a shallow clone, the boundary commits do not count. Commits that exist
only on a local branch that was never pushed count as the branch's work. The
denial lists the files and names the `sdd-gardening` skill. The script prints
nothing for every other command, outside a git repository, when the repository
has no remote-tracking branch, and when `docs/wip/` is gitignored.
