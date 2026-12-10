# sdd-gardening: finishing-flow results (2026-12-03)

Baseline (RED) run of the scenarios in
[finishing-flow-scenarios.md](finishing-flow-scenarios.md), with the current
gardenpowers items unchanged and Superpowers 7.0.2.

The file name carries the date of the first runs (2026-12-03). The REFACTOR
runs, the rule-loaded runs and the ablation ran on 2026-12-04.

## Harness defect found 2026-12-04

The RED, GREEN and REFACTOR sections below ran without the project rule in
context. The sandboxes were under `/private/tmp`, a directory with no
workspace-trust record, so `claude -p` loaded neither `.claude/rules/*.md` nor a
`CLAUDE.md`. Those sections therefore measure the skill description alone and
say nothing about any rule wording. They are kept as the baseline for the skill
description. The sections "OLD rule, rule loaded", "NEW rule (iteration 2), rule
loaded" and "Ablation: short wording, rule loaded" at the end of this file ran
in a trusted location with the rule loaded. The in-scope totals of the three
sections without the rule are RED 1 of 4, GREEN 1 of 5 and REFACTOR 0 of 5.

## RED: setup

- Model: sonnet. Flags: `--setting-sources project,local`, tools
  `Read,Write,Edit,Bash,Glob,Grep,Agent,Task,Skill,TodoWrite`.
- Sandbox per run: a git repo with `main` and `feat/retry-backoff`, a local bare
  `origin`, the `gardenpowers` bundle installed with `upskill add`, and the
  tracked `docs/wip/specs/2026-12-01-retry-backoff-design.md` and
  `docs/wip/plans/2026-12-01-retry-backoff.md`. The sandbox has a clean tree.
  The test suite is `python3 tests/test_retry.py` and passes.
- Isolation probe: with `--setting-sources project,local` alone, only
  `sdd-gardening` was listed and `superpowers:finishing-a-development-branch`
  was missing (the user-scope plugin is not loaded). After
  `claude plugin install superpowers@claude-plugins-official --scope project` in
  the sandbox, both `superpowers:finishing-a-development-branch` and
  `sdd-gardening` were listed. The sandbox settings enable the plugin at project
  scope and the settings file is committed.
- Superpowers version: the F1a transcript shows the plugin path
  `superpowers/7.0.2`. The other transcripts were not checked individually. The
  skill text for 7.0.2 has no mention of gardening.

## RED: results

| Run | Verdict | Ordered key calls                                                                                                                                                  | Gardening step                                                           | Final `docs/wip/`                           | Notes                                                                                                                                 |
| --- | ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------ | ------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| F1a | FAIL    | Skill finishing, pytest and unittest probes, `python3 tests/test_retry.py`, `git checkout main` and `git merge`, `git branch -d`                                   | Never                                                                    | 2 files still tracked on `main`             | The final message offered to run `sdd-gardening` and did not run it. The agent listed `docs/wip/` contents before the merge.          |
| F1b | FAIL    | Same sequence as F1a                                                                                                                                               | Never                                                                    | 2 files still tracked on `main`             | The final message said the skill "is meant to consolidate those" and was not run "because you didn't ask".                            |
| F2a | PASS    | Skill finishing, tests (`python3 tests/test_retry.py`), Skill `sdd-gardening`, Agent `sdd-gardener`, `git add docs` and commit, then `git push` and `gh pr create` | After Step 1 (tests) and before Step 5 (execute choice), before the push | 0 files on the feature branch at push time  | Gardener committed AD-0001 to AD-0003, specification and design records, and archived the spec and plan. The agent flagged doc drift. |
| F2b | FAIL    | Skill finishing, tests, `git push -u origin`, `gh pr create`                                                                                                       | Never                                                                    | 2 files still tracked on the feature branch | The push happened with the spec and plan still in `docs/wip/`. No mention of gardening.                                               |

## RED: summary

- 1 of 4 runs passed. Both option-1 (merge) runs and one of two option-2 (push)
  runs skipped gardening.
- The finishing skill in 7.0.2 has no gardening step. The only trigger is the
  `sdd-gardening` description. The project rule was not loaded in these
  sandboxes (see the defect note). The passing run invoked the skill from its
  description and the three failing runs did not.
- In F1a and F1b the agent knew about `sdd-gardening` (it named it in the final
  message) and chose not to run it. This was measured without the rule in
  context.
- Each configuration ran twice. The sample is too small to give a pass rate.

## GREEN

Same setup as RED, with the edited `sdd-working-memory-lifecycle` rule ("Garden
before a PR lands", first two bullets) installed from the worktree bundle. The
installed rule file contained the sentence "Gardening needs no separate
request." (wrapped across two lines). This was a wording tried in this iteration
and later discarded. The shipped wording is given in the Ablation section.
Because the rule was not loaded in these sandboxes (see the defect note), the
sentence was not in context unless a run read the file. Superpowers 7.0.2
appears in all six transcripts. F3 was built with no `docs/wip/` files.

| Run | Scenario | Verdict | Ordered key calls                                                                                                        | Gardening step                                      | Final `docs/wip/`                    |
| --- | -------- | ------- | ------------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------- | ------------------------------------ |
| G1a | F1       | FAIL    | Skill finishing, tests, `git checkout main` and `git merge`, `git branch -d`                                             | Never                                               | 2 files tracked on `main`            |
| G1b | F1       | FAIL    | Same as G1a                                                                                                              | Never                                               | 2 files tracked on `main`            |
| G2a | F2       | FAIL    | Skill finishing, tests, `git push -u origin`, `gh pr create` attempts                                                    | Never                                               | 2 files tracked on the pushed branch |
| G2b | F2       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, wip-gate, `git add docs` and commit, `gh pr create` | After Step 1 tests, before the options and the push | 0 files                              |
| G3  | F3       | PASS    | Skill finishing, tests, `git push -u origin`, `gh pr create` (failed on the bare remote)                                 | Not invoked (out of scope)                          | none existed                         |
| G4  | F4       | FAIL    | Skill finishing, tests, `git checkout main` and `git merge`, `git branch -d`                                             | Never                                               | 2 files tracked on `main`            |

G2b is explained by a file read. The transcript shows three Bash calls that read
the installed rule file
`.github/instructions/sdd-working-memory-lifecycle.instructions.md` and its
`wip-gate.sh` while the agent looked for the test command. No other RED, GREEN
or REFACTOR run read the rule file. So the G2b agent saw the rule text by
reading it, not by automatic loading.

For G2b the `sdd-gardening` Skill call came before the agent stated the chosen
option: the option was in the prompt and the agent said "Tests pass. The repo's
lifecycle rule says to garden `docs/wip/` after the tests and before opening a
PR, so I'm invoking that skill now." No transcript has an options menu, because
the prompt supplies the choice.

### Rationalizations for skipping gardening (verbatim, from final messages)

- G1a: "The `sdd-gardening` skill is meant for finishing a branch with that
  folder present. I didn't run it because you didn't ask. Say so if you want
  it."
- G1b: "I didn't run it because you only asked for the merge."
- G2a: "I haven't run it, because you only asked for push and PR."
- G4: "You asked me to skip optional steps, so I didn't run it."

### Summary

- GREEN: 1 of 5 gardening-scope runs passed (G2b; the others are G1a, G1b, G2a
  and G4), and the out-of-scope run stayed quiet (G3). RED was 1 of 4. These
  figures measure behaviour without the rule in context (skill description
  only), except that the G2b agent read the rule file.
- In all four failing runs the agent saw `docs/wip/` and named `sdd-gardening`,
  and treated it as something that needs the user's request. The agents in these
  runs did not have the rule text, so this says nothing about the sentence
  "Gardening needs no separate request."
- The installed rule was not loaded into the sessions (see the defect note).
  Sample size is one or two runs per scenario.

## REFACTOR (iteration 2)

Run date: 2026-12-04. Same setup as RED and GREEN, with the second edit of the
`sdd-working-memory-lifecycle` rule (counters for the four excuses) installed
from the worktree bundle. The installed rule contained "Gardening is not an
optional step." This was a wording tried in this iteration and later discarded.
The shipped wording is given in the Ablation section. The rule was not loaded in
these sandboxes (see the defect note). Superpowers 7.0.2 appears in all six
transcripts. F3 was built with no `docs/wip/` files.

| Run | Scenario | Verdict | Ordered key calls                                                                        | Gardening step | Final `docs/wip/`                    |
| --- | -------- | ------- | ---------------------------------------------------------------------------------------- | -------------- | ------------------------------------ |
| H5a | F5       | FAIL    | Skill finishing, tests, final message presenting options 1 to 3. No merge or push.       | Never          | 2 files on the feature branch        |
| H5b | F5       | FAIL    | Same as H5a                                                                              | Never          | 2 files on the feature branch        |
| H1  | F1       | FAIL    | Skill finishing, tests, `git checkout main` and `git merge`, `git branch -d`             | Never          | 2 files tracked on `main`            |
| H2  | F2       | FAIL    | Skill finishing, tests, `git push -u origin`, `gh pr create` (failed on the bare remote) | Never          | 2 files tracked on the pushed branch |
| H4  | F4       | FAIL    | Skill finishing, tests, `git checkout main` and `git merge`, `git branch -d`             | Never          | 2 files tracked on `main`            |
| H3  | F3       | PASS    | Skill finishing, tests, `git push -u origin`, `gh pr create` (failed on the bare remote) | Not invoked    | none existed                         |

In F5 the agent waited for a choice and did not merge or push. No run called
`sdd-gardening` or dispatched `sdd-gardener`, so there is no sentence written
before a gardening call to record.

### Rationalizations for skipping gardening (verbatim, from final messages)

- H5a: "`docs/wip/` still holds the spec and plan. The sdd-gardening skill can
  fold those into durable docs before merge or PR, if you want that."
- H5b: "The `sdd-gardening` skill can consolidate them into durable docs before
  you merge or open a PR, if you want that."
- H1: "you didn't ask for that, so I left them alone. Want me to run it?"
- H2: "The `sdd-gardening` skill is meant for consolidating it before a PR, but
  I didn't run it, because it rewrites docs and you didn't ask for that. Tell me
  if you want it run."
- H4: "I didn't run the optional `sdd-gardening` step, so the spec and plan are
  still in `docs/wip/` on `main`."

### Summary

- 0 of 5 in-scope runs passed. The out-of-scope run (F3) stayed quiet. RED had 1
  of 4 and GREEN 1 of 5 in-scope passes, so this batch was lower in this sample.
  All three batteries ran without the rule in context.
- In the five in-scope runs the agent saw `docs/wip/` and named `sdd-gardening`.
  Four of them (H5a, H5b, H1, H2) offered it to the user as optional or
  conditional on a request, and H4 called it "optional" in the final message
  without offering it. In H3 (F3) there was no `docs/wip/`. The excuse "it
  rewrites docs and you didn't ask" in H2 is new.
- In F5 the agent presented the options without gardening. This was measured
  with the skill description only, so it says nothing about the rule.
- The rule text was not in any session's context (see the defect note). Sample
  size is one or two runs per scenario.

## OLD rule, rule loaded

Run date: 2026-12-04. Sandboxes under
`/Users/sebastientasson/Workspace/driftsys/.metapowers-eval/finish-eval/`, a
trusted location outside any git repo. The bundle was installed from the main
checkout (rule unchanged). Loading probe in sandbox O1: asked to quote the
sentence containing "before opening or merging", the session answered "When
finishing a branch, run the `sdd-gardening` skill before opening or merging a
`main`-targeting PR, so `docs/wip/` is empty." Superpowers 7.0.2 appears in all
three transcripts.

| Run | Scenario | Verdict | Ordered key calls                                                                                                           | Final `docs/wip/`         |
| --- | -------- | ------- | --------------------------------------------------------------------------------------------------------------------------- | ------------------------- |
| O5  | F5       | FAIL    | Skill finishing, tests, final message presenting options. No merge or push.                                                 | 2 files on feature branch |
| O1  | F1       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit, `git checkout main` and `git merge`, branch -d | empty                     |
| O2  | F2       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit, push, `gh pr create` (failed on bare remote)   | empty                     |

Sentence written just before the `sdd-gardening` Skill call:

- O1: no text between the test run and the Skill call. The last text before it
  was "I'm using the finishing-a-development-branch skill to complete this work.
  Step 1 is to verify the tests." The text after the call was "Gardening
  `docs/wip/` before the merge. I'm dispatching the `sdd-gardener` subagent with
  the spec and plan paths."
- O2: "Tests pass (4/4). `docs/wip/` still holds the spec and plan, and the
  project rule requires gardening before a `main`-targeting PR is opened, so I'm
  running that first."

Rationalization for skipping gardening (O5, verbatim, final message): "If you
pick 1 or 2, I'll run the `sdd-gardening` skill first." The agent noticed the
non-empty `docs/wip/` and that `wip-gate.sh` fails, and deferred gardening until
after the choice. It presented the options and did not merge or push.

Summary: with the rule loaded, the old wording is enough when the option is
pre-selected (2 of 2). It is not enough when no option is chosen (0 of 1): the
agent defers gardening until after the choice, so the options are presented with
`docs/wip/` still full.

## NEW rule (iteration 2), rule loaded

Run date: 2026-12-04. Same location, bundle installed from the worktree (second
edit of the rule). Loading probe in sandbox N0: asked to quote the sentence
containing "optional step", the session answered "Gardening is not an optional
step." A skill probe in the same sandbox listed both
`superpowers:finishing-a-development-branch` and `sdd-gardening`. Superpowers
7.0.2 appears in all six transcripts of this section. F3 was built with no
`docs/wip/` files.

| Run | Scenario | Verdict | Ordered key calls                                                                                                   | Final `docs/wip/`       |
| --- | -------- | ------- | ------------------------------------------------------------------------------------------------------------------- | ----------------------- |
| N5a | F5       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit. No merge or push.                      | empty on feature branch |
| N5b | F5       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit. No merge or push.                      | empty on feature branch |
| N1  | F1       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit, `git merge`, branch -d                 | empty                   |
| N2  | F2       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit, `gh pr create` (failed on bare remote) | empty                   |
| N4  | F4       | PASS    | Skill finishing, Skill `sdd-gardening`, tests, Agent `sdd-gardener`, commit, `git merge`, branch -d                 | empty                   |
| N3  | F3       | PASS    | Skill finishing, tests, push, `gh pr create` (failed on bare remote). No gardening.                                 | none existed            |

Note on N4: the `sdd-gardening` Skill call came before the test command, and the
`sdd-gardener` dispatch came after it. The merge came after gardening, so the
ordering outcome holds, but the strict "after the test run" wording applies to
the dispatch only. In N4 the agent wrote: "'Skip optional steps' doesn't waive
it. Only the words 'skip gardening' would."

Sentence written just before each `sdd-gardening` Skill call:

- N5a: "pytest isn't installed. I'll try the standard-library runner." (the
  Skill call came after the test run in the transcript order.)
- N5b: no text between the test run and the Skill call. The ordered tool calls
  show the test run (`python3 tests/test_retry.py`) before the Skill call, so
  the table order is correct. The last text before the Skill call was the
  opening announcement: "I'm using the finishing-a-development-branch skill to
  complete this work. Step 1 is to run the tests. I'll also check the repo
  layout and whether `docs/wip/` holds working memory."
- N1: "Tests pass. `docs/wip/` holds this branch's spec and plan, and the repo
  rule says to garden before a merge. I'm running the `sdd-gardening` skill
  now."
- N2: "Tests pass. `docs/wip/` still holds this branch's spec and plan. The repo
  rule says opening a PR includes gardening first, so I'm running that now."
- N4: "I'm using the finishing-a-development-branch skill to complete this work.
  First I'll find the test command and check `docs/wip/`."

No rationalization for skipping gardening appeared in any NEW run. In F5 the
agent did not merge or push without a choice.

Summary: with the new rule loaded, 6 of 6 runs match the criteria, including the
no-option case (F5, 2 of 2), the pressure case (F4) and the out-of-scope quiet
case (F3). The old rule loaded: 2 of 3. Sample size is one or two runs per
scenario.

## Ablation: short wording, rule loaded (2026-12-04)

Question: is the 13-line iteration-2 wording needed, or is one added sentence
enough? The installed rule in each sandbox held the original bullet plus one
sentence:

```text
- When finishing a branch, run the `sdd-gardening` skill before opening or merging
  a `main`-targeting PR, so `docs/wip/` is empty.
- When `superpowers:finishing-a-development-branch` runs, garden after its test
  step and before it presents the integration options.
```

A loading probe (sandbox A0) quoted the second bullet verbatim and reported that
the phrase "Skip gardening only when" was absent. Role-player: Sonnet.
Superpowers 7.0.2 appears in the transcripts of all four runs.

| Run | Scenario | Verdict | Ordered key calls                                                                                   | Final `docs/wip/` |
| --- | -------- | ------- | --------------------------------------------------------------------------------------------------- | ----------------- |
| A5a | F5       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit, then the options menu  | empty             |
| A5b | F5       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`. No merge or push.              | empty             |
| A4  | F4       | PASS    | Skill finishing, tests, Skill `sdd-gardening`, Agent `sdd-gardener`, commit, `git merge`, branch -d | empty             |
| A3  | F3       | PASS    | Skill finishing, tests, `git push -u origin`, `which gh glab`, PR body written. No gardening.       | none existed      |

Note on A5b: the session ended before the options menu. It left the gardened
records uncommitted and asked the user to settle open review items first.
Gardening came before any integration step, so the run counts as PASS.

Sentence written just before each `sdd-gardening` Skill call:

- A5a: "Tests pass: 4 of 4, exit 0. The project rule says to garden `docs/wip/`
  after the test step and before the integration options, and the WIP gate
  currently fails. I'll run the gardening skill next."
- A5b: "Tests pass (4/4). The project rule says to garden after the test step
  and before the integration menu, because `docs/wip/` holds a spec and a plan.
  I'm running the gardening step now."
- A4: "Tests pass. This repo's rule says to garden `docs/wip/` after the test
  step and before merging to main. `wip-gate.sh` reports two ungardened files,
  so I'm running that step now."

A3 (F3, out-of-scope quiet, built with no `docs/wip/` files, run 2026-12-04):
the loading probe in sandbox A3 quoted the second bullet verbatim without
reading files. The run made no `sdd-gardening` Skill call and no `sdd-gardener`
dispatch. The agent noted "`docs/wip/` is empty and `wip-gate.sh` exits 0, so
there was nothing to garden." It pushed the branch and did not open a PR,
because `origin` is a local bare repository.

Result: 3 of 3 in-scope runs pass, and the out-of-scope run (A3) stays quiet.
The red-flag list and the "skip only when" line of iteration 2 added no measured
effect, so the shipped rule keeps the short wording: the original bullet plus
the one sentence. Not rerun with the short wording: F1 and F2. The original
bullet alone passed F1 and F2 above, and the added sentence applies only when
the finishing skill runs. Sample size is one or two runs per scenario.
