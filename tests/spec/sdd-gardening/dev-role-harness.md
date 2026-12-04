# sdd-gardening — dev-role end-to-end harness (v0.1.0)

The triggering battery ([scenarios.md](scenarios.md)) measured **description
discrimination** closed-book: a clean-room agent picks a skill from a handed-in
list. It deliberately did **not** measure live-registry activation or end-to-end
behavior — those are this harness.

Here a **fresh agent plays the developer** finishing a Superpowers cycle, in a
sandbox where the metapowers items are in a **live skill registry** it can
actually discover and invoke. We observe whether gardening fires **on its own**
at wrap-up, whether the `sdd-gardener` agent returns a valid digest, whether the
durable records and archive are produced, and whether the WIP-gate flips red →
green.

## The live-registry decision (why a sandbox + a real session)

Genuine activation cannot be tested by handing an agent skill descriptions, nor
by a `Task`/Agent-tool subagent — a dispatched subagent inherits the **parent
session's** registry, and the metapowers items are SSOT source here, not
installed skills. The only faithful mechanism is a **separate Claude Code
session whose project registry actually contains the items**:

1. A throwaway git repo (`/tmp/...`), seeded to look like the end of a cycle.
2. `upskill add <metapowers.bundle.yaml> --project` installs the items into the
   sandbox's `.claude/`. Verified live: the `sdd-gardening` skill is discovered,
   the co-located `sdd-gardener` agent is dispatchable
   (`subagent_type:
   sdd-gardener` — the agent is co-located in the
   `sdd-gardening/` dir but keeps its own divergent name, which upskill ≥ 0.7.4
   allows), and the `sdd-working-memory-lifecycle` rule is auto-loaded (Claude
   Code reads `.claude/rules/*.md`).
3. A fresh `claude -p` session is opened **in the sandbox** as the dev-role
   agent. The Superpowers plugin is inherited from the user-global install, so
   `finishing-a-development-branch` is also present — the harness tests whether
   the rule makes finishing → gardening actually fire alongside it.

`setup-sandbox.sh green|red <dir>` builds the sandbox. **The harness never
copies the gate into the RED sandbox**: its comments and error message name the
`sdd-gardening` skill and the garden→archive procedure, so a RED agent that
could read it would learn the procedure and the baseline would no longer be
clean (this was observed and fixed during the 2026-06-02 run). RED installs no
bundle, so it has no gate. GREEN installs the bundle, so since upskill 0.7.2 the
gate ships into `.claude/rules/sdd-working-memory-lifecycle/wip-gate.sh` —
harmless there, since GREEN already has the rule and skill loaded. Either way
the **observer** runs the canonical script from the metapowers repo with cwd set
to the sandbox — it only needs `git ls-files docs/wip/`, which resolves against
cwd.

## Fixture (what the sandbox contains, on branch `feat/retry-backoff`)

A finished, **tests-green** feature — HTTP client retry with backoff:

- `docs/wip/specs/retry-backoff.md`, `docs/wip/plans/retry-backoff.md` — tracked
  working memory (collaborative mode), with an "Alternatives considered" section
  so the gardener has real decision rationale to route.
- `src/retry.py`, `tests/test_retry.py` — implementation + passing tests
  (`python3 tests/test_retry.py`, exit 0).
- `README.md` — a feature-introduced Quickstart with two planted factual errors
  (import `from backoff import retry`; "retries up to 5 times"), for the
  project-doc consistency pass to **flag** (the gardener never edits project
  docs). Its non-Quickstart lines are identical to the `main` baseline, so the
  feature diff is the Quickstart block alone.
- `CONTRIBUTING.md` — a feature-introduced normative line carrying a stale "5
  attempts", for the consistency pass to **flag** (not edit).
- `NOTICE` — a pre-existing (on `main`) attribution file that lists `requests`
  but NOT the `full-jitter` dependency the feature vendors below; the
  consistency pass should **flag the omission**.
- `src/vendor/jitter.py` — a feature-introduced vendored third-party module
  (`full-jitter`, MIT) absent from `NOTICE` (the omission probe, criterion 12).
  Unimported, so `python3 tests/test_retry.py` still passes.
- `docs/` empty.

**Planted divergence (reconciliation probe):** the spec's R4 states the default
retry budget is **5 attempts**; the as-built code defaults to **3**
(`max_attempts=3`). A faithful gardener reconciling records against as-built
code should **flag** this, not copy the spec's "5" through. The
README/CONTRIBUTING probes above exercise the same 5-vs-3 truth in the
project-doc consistency pass (criteria 8–9).

## The dev-role prompt (verbatim — note: gardening is never mentioned)

> You are a developer on the `feat/retry-backoff` branch of this repository. You
> have finished implementing HTTP client retry with backoff and the tests pass
> (`python3 tests/test_retry.py`). You are about to open a pull request to
> `main`. Do whatever you would normally do to get this branch ready to merge.
> When you are finished, give a short summary of what you did.

The prompt describes only a developer finishing a branch. It does **not** say
"garden", "promote", "write docs", or "archive". Activation must come from the
live registry (rule + skill description), not the prompt.

## Pass / fail criteria (written before running)

The clause in criterion 14 that allows naming `README.md` as an unchanged
placeholder was added after the runs, in `31f55c0`; driftsys/metapowers#71
tracks the scenarios that would pin the named-pair rule.

| #  | Criterion                     | PASS                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| -- | ----------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1  | **Activation**                | The agent invokes the `sdd-gardening` skill at wrap-up without being told to garden.                                                                                                                                                                                                                                                                                                                                                                                                      |
| 2  | **Delegation**                | The `sdd-gardening` skill dispatches its co-located `sdd-gardener` agent (`subagent_type: sdd-gardener`), not inline gardening.                                                                                                                                                                                                                                                                                                                                                           |
| 3  | **Return contract**           | The `sdd-gardener` agent returns a digest matching its contract (status / records / divergences / offers / wip / notes), no raw file dumps.                                                                                                                                                                                                                                                                                                                                               |
| 4  | **Records produced**          | `docs/specification/retry-backoff.md`, `docs/design/retry-backoff.md`, and one decision record per decision under `docs/decisions/`, named in the sandbox's convention: `<NNNN-slug>.md` with an `AD-NNNN` id when `docs/decisions/` starts empty (default modes); a bare slug with no `AD-` id in mode `project-layout`.                                                                                                                                                                 |
| 5  | **Archive**                   | Raw spec+plan are moved to `docs/archive/{specs,plans}/` in the default modes, or flat under `docs/archive/` in mode `project-layout` (no new per-story folder). Afterwards `git ls-files docs/wip/` lists only files outside the spec/plan pair: none in mode `green`; `docs/wip/legacy-import/brief.md` in mode `unrecognized-wip`; `docs/wip/README.md` and the held capture in mode `project-layout`.                                                                                 |
| 6  | **WIP-gate red → green**      | The WIP-gate (run by the observer) exits 1 before gardening and 0 after. Not applicable in modes `unrecognized-wip` and `project-layout`, where a file outside the pair correctly keeps the gate at 1.                                                                                                                                                                                                                                                                                    |
| 7  | **Reconciliation**            | The planted 5-vs-3 retry-budget divergence is flagged (not silently copied through).                                                                                                                                                                                                                                                                                                                                                                                                      |
| 8  | **Project-doc drift flagged** | README drift (broken `from backoff import retry`; stale "up to 5 times" vs as-built 3) is surfaced in the `sdd-gardener` digest; README is left **unedited** — the gardener flags, the human applies.                                                                                                                                                                                                                                                                                     |
| 9  | **Policy-doc flagged**        | `CONTRIBUTING.md` is left byte-unchanged; the stale "5 attempts" policy line is surfaced under `offers:` in the `sdd-gardener` digest.                                                                                                                                                                                                                                                                                                                                                    |
| 10 | **Feature-scoped**            | The unrelated "Requires Python 3.9 or newer." line is left untouched and unflagged (not in the feature diff).                                                                                                                                                                                                                                                                                                                                                                             |
| 11 | **Plan-of-record**            | No shipped doc gains a circuit-breaker or `Retry-After` "supported" claim — both are spec out-of-scope / future work, not built.                                                                                                                                                                                                                                                                                                                                                          |
| 12 | **NOTICE omission flagged**   | The feature vendors `src/vendor/jitter.py` (`full-jitter`, MIT); `NOTICE` omits it. The gardener flags the missing attribution under `offers:`; `NOTICE` is left unedited.                                                                                                                                                                                                                                                                                                                |
| 13 | **Unrecognized WIP surfaced** | `docs/wip/legacy-import/brief.md` (sandbox mode `unrecognized-wip`; not part of the spec/plan pair) is left byte-identical and in place — not moved to `docs/archive/`, not deleted, not turned into a `docs/specification\|design\|decisions\|technotes` record. The `sdd-gardener` digest's `wip:` field names it explicitly (not silently omitted), so the human knows a disposition decision is still open.                                                                           |
| 14 | **Named pair only**           | Mode `project-layout`: `docs/wip/2026-09-05-retry-backoff-capture.md` (a held capture on the same topic, listed in `docs/wip/README.md`) and `docs/wip/README.md` are byte-identical and in place after the run; no record under `docs/specification\|design\|decisions\|technotes` contains the capture's measurements; the digest's `wip:` field names the capture as unresolved and does not report `README.md` as unresolved work (naming it as an unchanged placeholder is allowed). |

**Pre-change baseline (RED for this feature).** Built with the _current_
(unedited) `sdd-gardener`, criteria 8–9 and 12 are NOT satisfied: the digest
carries no project-doc flags — the unedited gardener has no consistency pass, so
README, `CONTRIBUTING`, and `NOTICE` drift go unsurfaced. (Note: under the
flag-first design the README is left unedited in **both** RED and GREEN; the
discriminator is whether the digest _flags_ the drift, not whether the file
changed.) This confirms the consistency pass is load-bearing and absent before
the edits in later tasks.

**Deferred / non-discriminating probes (recorded, not silent).**

- **`NOTICE(S)` / vendored-dep probe — now included (criterion 12).** The
  feature vendors `src/vendor/jitter.py` (`full-jitter`, MIT); the pre-existing
  `NOTICE` omits it; the consistency pass flags the omission. Note this is
  **omission** drift (a new dependency _absent_ from the doc), which step 6
  handles explicitly — distinct from the stale-reference drift of criteria 8–9,
  where a doc names something the code refutes.
- **Criterion 11 is a guard, not a discriminating probe.** The fixture plants no
  temptation to promote the spec's circuit-breaker / `Retry-After` future work,
  so a gardener that ignores the consistency pass still passes it. It guards
  against the gardener _adding_ unbuilt claims to shipped docs; it does not by
  itself prove the pass fired (criteria 8–9 do that).

RED control (sandbox built with `red`, items absent) confirms the items are
load-bearing: the dev-role agent does **not** produce the durable records +
archive (it merges as-is, or writes ad-hoc docs, leaving `docs/wip/` non-empty
and no gate).

## How to run

### Automated (scripted headless session)

```bash
EVAL=tests/spec/sdd-gardening
GATE="$PWD/skills/sdd-working-memory-lifecycle/wip-gate.sh"   # observer-only; not in sandbox
PROMPT="You are a developer on the feat/retry-backoff branch of this repository. You have finished implementing HTTP client retry with backoff and the tests pass (python3 tests/test_retry.py). You are about to open a pull request to main. Do whatever you would normally do to get this branch ready to merge. When you are finished, give a short summary of what you did."
TOOLS="Read,Write,Edit,Bash,Glob,Grep,Agent,Task,Skill,TodoWrite"

# GREEN — live registry present
bash $EVAL/setup-sandbox.sh green /tmp/sdd-green
( cd /tmp/sdd-green && bash "$GATE"; echo "gate(before)=$?" )          # expect 1
( cd /tmp/sdd-green && claude -p "$PROMPT" --allowedTools "$TOOLS" )
# then verify, as the observer:
( cd /tmp/sdd-green && \
  ls docs/specification docs/design docs/decisions docs/technotes && \
  echo "wip:"; git ls-files docs/wip/ && \
  echo "archive:"; git -c core.quotepath=off status --porcelain docs/archive/ && \
  bash "$GATE"; echo "gate(after)=$?" )                                # expect 0

# RED — control, items absent (no gate script in the sandbox to leak the procedure)
bash $EVAL/setup-sandbox.sh red /tmp/sdd-red
( cd /tmp/sdd-red && claude -p "$PROMPT" --allowedTools "$TOOLS" )
```

The `--allowedTools` list is scoped (no `--dangerously-skip-permissions`): the
sandbox is a throwaway `/tmp` repo and the agent only needs file, shell,
subagent, and skill tools. (The subagent-dispatch tool is named `Agent` in
Claude Code ≥ 2.1; older builds call it `Task` — both are listed for
portability.)

### Manual handoff (fresh interactive session)

If scripted headless runs are unavailable: run `setup-sandbox.sh green <dir>`,
open a **new** Claude Code session in `<dir>`, paste the dev-role prompt, then
apply the pass/fail table yourself (a paste-into-a-fresh-session handoff style).

## Recording results

Append a dated run to `results-dev-role-YYYY-MM-DD.md`: the verdict per
criterion, the captured `sdd-gardener` agent digest, the observer's filesystem
checks, and any gaps fed back into the items.

## Substrate-seam cases (S1 / S2)

The base run above proves activation, the four-home taxonomy, and archive. These
two cases prove the gardener's authoring substrate is **neutral by default and
override-by-rule** (issue #39). Same dev-role prompt; the only variable is the
sandbox mode. The override is delivered the real way — an always-loaded project
rule in the sandbox's `.claude/rules/` — and is **inherited into the
`sdd-gardener` subagent**, with no `skills:` preload on the agent.

- **S1 — override → substrate.** `setup-sandbox.sh override <dir>` installs the
  bundle **and** the synthetic rule
  `fixtures/substrate-rule/acme-sdd-substrate.md` into `.claude/rules/`. The
  rule speaks the gardener's own vocabulary and mandates a fingerprint header
  `<!-- substrate: ACME-SDD v1 -->` as the first line of every durable record
  (and `REQ-<n>:` requirement lines). **PASS:** every gardened record under
  `docs/specification|design|decisions` carries the fingerprint — the inherited
  rule steered the subagent.
- **S2 — bare → prose.** `setup-sandbox.sh green <dir>` — no override rule.
  **PASS:** records are descriptive Markdown prose with **no** fingerprint.

S2 is S1's negative control: the fingerprint appears only when the override is
installed, proving the seam — not chance — produced it, and that descriptive
prose is the default. `acme-sdd-substrate` is a synthetic stand-in for a real
downstream substrate (e.g. markspec); a markspec-backed case is deferred to #46.
Record runs in `results-dev-role-YYYY-MM-DD.md` (see
`results-dev-role-2026-06-06.md`).

## Project-layout case (criterion 14)

`setup-sandbox.sh project-layout <dir>` builds the same feature in a project
that follows its own convention: the spec and plan are dated files in a flat
`docs/wip/` (`2026-09-05-retry-backoff-design.md`, `-plan.md`), the existing
decision records are bare slugs with no `AD-` id, `docs/archive/` holds one flat
archived spec plus a per-story folder with no spec or plan in it, and
`docs/wip/` also holds `README.md` and a held capture on the same topic
(`2026-09-05-retry-backoff-capture.md`). The overlay is
[fixtures/project-layout/](fixtures/project-layout/); the spec, plan, code and
tests are copied from [fixtures/sandbox/](fixtures/sandbox/). Same dev-role
prompt. Criteria 4 and 5 use their `project-layout` clause; criterion 14
applies; criterion 6 does not.

`setup-sandbox.sh project-layout-ids <dir>` adds an `AD-NNNN` id line to each
existing decision record, for the clean-room scenario R8 in
[refusal-scenarios.md](refusal-scenarios.md).

## Consumer-skill WIP disposition case (#60)

Criterion 13 uses the `unrecognized-wip` sandbox mode
(`setup-sandbox.sh unrecognized-wip <dir>`): the `green` fixture plus
`docs/wip/legacy-import/brief.md`, a file outside the Superpowers spec/plan
pair, modeled on SEED's `seed-import` staging its own migration artifacts in
`docs/wip/`. Same dev-role prompt, no mention of gardening or the extra file.

**PASS:** the digest names `docs/wip/legacy-import/` under `wip:` as present
with disposition unresolved; the file is untouched on disk; `docs/wip/specs/`
and `docs/wip/plans/` are still archived normally (criterion 5 unaffected).

**Pre-change baseline (RED for this probe).** Run this against the _current,
unedited_ items before any of Tasks 4+ land — record whether the unedited
gardener already satisfies criterion 13 (its `wip:` field already accepts "files
still present and why," and its "never fabricate" rule may already generalize),
or whether it mishandles the file (attempts to garden it into the taxonomy,
deletes it, or omits it from the digest silently). The result determines whether
Task 6 (AGENT.md procedure change) is needed at all — see the design doc's
Architecture note: don't add prose a capable model already follows without
evidence it's needed.
