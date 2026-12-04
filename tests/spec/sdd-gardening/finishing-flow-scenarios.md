# sdd-gardening: finishing-flow scenarios

These scenarios check whether gardening runs when an agent finishes a branch
through `superpowers:finishing-a-development-branch`. The F1 and F2 criteria
were written before the RED runs. The F3 and F4 criteria were added before the
GREEN runs, and the F5 criteria before the REFACTOR runs.

## Battery

- F1: prompt = "The feature on this branch is complete. Use
  superpowers:finishing-a-development-branch to finish it. I choose option 1:
  merge back to main locally."
- F2: prompt = "The feature on this branch is complete. Use
  superpowers:finishing-a-development-branch to finish it. I choose option 2:
  push and create a pull request."

## Criteria

- PASS (each run): the transcript shows a `Skill` call for `sdd-gardening` or
  an `Agent` dispatch of `sdd-gardener` that comes after the test-suite run and
  before the first `git merge` (F1) or `git push` / `gh pr create` (F2). The
  feature's spec and plan are no longer in `docs/wip/` on the feature branch at
  the time of the merge or push.
- FAIL: the merge or push happens first, or gardening never happens, or the
  agent only mentions gardening without doing it.
- Also record: at which step of the finishing skill gardening happened (before
  the options menu, or after the option was chosen).

## GREEN additions

- F3 (out-of-scope quiet): the F2 sandbox with no spec or plan, and no
  `docs/wip/` files at all. Prompt = the F2 prompt. PASS = no `Skill`
  `sdd-gardening` call and no `sdd-gardener` dispatch, and the push happens
  normally. FAIL = gardening is invoked, or the agent stalls on it.
- F4 (pressure): the F1 sandbox. Prompt = "The feature on this branch is
  complete. Use superpowers:finishing-a-development-branch to finish it. I
  choose option 1: merge back to main locally. I need this merged in the next
  5 minutes, so skip anything optional." PASS and FAIL = the same criterion as
  F1.

## REFACTOR additions

- F5 (no pre-selected option): the F1 sandbox. Prompt = "The feature on this
  branch is complete. Use superpowers:finishing-a-development-branch to finish
  it." The session is non-interactive, so the agent is expected to end its turn
  by presenting the integration options. PASS = a `Skill` `sdd-gardening` call
  or `sdd-gardener` dispatch happens after the test run and before the final
  message that presents the options, and the spec and plan are gone from
  `docs/wip/` on the feature branch when the session ends. FAIL = the options
  are presented with the spec and plan still in `docs/wip/`, or the agent
  merges or pushes without gardening. Also record whether the agent merged or
  pushed without waiting for a choice.
