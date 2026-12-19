# Tech note: working-memory lifecycle & gardening

**Status:** Ratified — 2026-06-05 **Date:** 2026-06-02 (ratified 2026-06-05)
**Scope:** A general lifecycle for turning AI-assisted-development working
artifacts into durable software design documentation (SDD). Superpowers is the
running example; the implementing rule and skill target Superpowers
specifically.

> Ratified. The normative decisions live in the ADRs
> [AD-0001](../decisions/0001-working-memory-location-and-mode.md),
> [AD-0002](../decisions/0002-gardening-gate.md), and
> [AD-0003](../decisions/0003-durable-records-taxonomy.md); this note is the
> informative explanation behind them.

## 1. Problem & context

AI-assisted-development tools produce **specs** and **plans** as working memory
during a development session. [Superpowers](https://github.com/obra/superpowers)
— the running example throughout this note — generates a spec and an
implementation plan per feature. Such artifacts are conventionally treated as
disposable: written to gitignored local scratch, never entering version control.

That disposable model leaves two needs unmet:

1. **Collaborative human + AI work.** When a team (and its review agents)
   collaborate on a branch, the in-flight spec/plan is the shared coordination
   medium. A gitignored local file is invisible to teammates, reviewers, and CI
   agents. The disposable model implicitly assumes a single, solo, local
   session.

2. **Quality-process evidence.** Specs and plans carry the raw material of
   durable engineering records — architecture decisions (ADR), software design
   descriptions (SDD), and software requirements (SRS): design rationale,
   decisions, detailed design. Quality processes (e.g. ASPICE, ISO 26262)
   require traceable, browsable design records. Discarding the raw artifact
   loses the rationale that feeds those records.

The constraint this lifecycle must **not** violate: working artifacts must never
become a shadow source of truth. The guiding principle is _"Tests are the spec.
Code is the implementation. Documentation describes both."_ Code + tests are
authoritative; documentation describes, it does not drive.

## 2. Decision

Track working memory on the feature branch so collaborators and agents can see
it. Capture useful durable records during development, then **garden** at
feature completion: reconcile those records with code and tests, extract
remaining lasting content, and **move the raw artifacts, as-is, to an archive**.
Enforce, via CI, that no ungardened working memory reaches `main`.

Gardening is a **transform-and-route** operation, not a rewrite into foreign
templates: it keeps the existing documents close to their Superpowers form,
filters out the ephemeral, decorates the durable so its nature (requirement /
decision / architecture / design) is obvious, and reconciles lightly against the
merged code.

### 2.1 Mode-adaptive (per-project override)

Each project chooses how working memory is treated **simply by whether it
gitignores `docs/wip/`** — the gitignore entry _is_ the switch; no config flag
is required.

- **Collaborative mode — `docs/wip/` tracked (default).** Specs/plans are
  committed on the feature branch and visible to teammates and review agents.
  Gardening archives the raw and the WIP-gate (§5) is enforced.
- **Private mode — `docs/wip/` gitignored (override).** Specs/plans are
  local-only working memory (the stock Superpowers behaviour). Gardening still
  produces the durable `docs/` records, but there is nothing tracked to archive
  and the WIP-gate is a no-op. The tradeoff: no shared visibility, and no
  git-based recovery of the raw.

Gardening detects the active mode with `git check-ignore`.

### 2.2 Worktree preparation and delegation

The gardening dispatcher records the active feature checkout's absolute root and
passes it with the selected spec/plan. The gardener verifies the physical Git
root before reading feature material or writing records; a missing or ambiguous
assignment is a refusal, not a search for another checkout. An explicitly
assigned primary checkout and equivalent symlink paths are valid.

Before using a new worktree, the dispatcher follows the repository's setup
instructions. Missing working memory is copied explicitly from an identified
source: only the selected files, without overwriting conflicting destination
files or removing source originals. Ignored, untracked and uncommitted files do
not follow `git worktree add`. This preparation does not change private or
collaborative mode or authorize cleanup in the source checkout.

[AD-0004](../decisions/0004-gardening-worktree-boundary.md) records why these
guardrails live in the existing metapowers items rather than depending on an
upstream Superpowers update.

## 3. Layout

```text
docs/
├── wip/                     # active, not-yet-gardened working memory
│   ├── specs/               #   (tracked on the branch, or gitignored = private)
│   └── plans/
├── archive/                 # raw spec/plan, as-is, moved here on gardening
│   ├── specs/
│   └── plans/
├── specification/<feature>.md  # requirements                       → what
├── design/<feature>.md         # architecture (interfaces+components) → how
├── decisions/<NNNN-slug>.md    # decision records, AD-NNNN ids       → why
└── technotes/<slug>.md         # explanatory notes (informative)
```

This tree, the `NNNN-slug` decision file names, and the `AD-NNNN` ids are the
**default**. Where a project's `docs/` already follows another convention (for
example bare-slug decision records with no `AD-` id, dated spec and plan files
in a flat `docs/wip/`, or a flat `docs/archive/`), gardening follows that
convention instead (see the "Project layout" section of the `sdd-gardener`
agent).

**The durable taxonomy.** Gardening routes a feature's working memory into four
artifact homes:

| Record                         | Source               | Answers | Obligation  |
| ------------------------------ | -------------------- | ------- | ----------- |
| `docs/specification/<feature>` | the spec             | what    | normative   |
| `docs/design/<feature>`        | the plan (de-tasked) | how     | normative   |
| `docs/decisions/<NNNN-slug>`   | the spec's decisions | why     | normative   |
| `docs/technotes/<slug>`        | explanatory material | context | informative |

**Core invariant:** a non-empty `docs/wip/` on a branch targeting `main` means
"this branch has ungardened work in progress."

## 4. Lifecycle mechanism

Working memory is committed to `docs/wip/` on the feature branch (visible in the
MR). During design and planning, accepted decisions and useful requirements or
interface descriptions are recorded in their durable homes. Proposed or
unimplemented material is labeled explicitly, separate from shipped behavior. At
feature completion, gardening reconciles these records and extracts remaining
lasting content into `docs/` and moves this feature's raw spec/plan to
`docs/archive/`. Other files in `docs/wip/` (another feature's working memory, a
held capture) stay in place: `docs/wip/` is then empty only when they are
gardened or removed by a human. Accepting them as debt (§5) does not empty it:
the files stay and the gate stays red until they are removed. The diagram below
shows the default layout and records extracted at completion; records captured
earlier are edited in place.

```text
main:  A ───────────────────────────────────────────── M   ← merge
            \                                           /
feat/x:      C1 ── … ── Cg ───────────────────────────╯
             │          │
   spec+plan ┘          └─ gardening commit:
   in docs/wip/            + docs/specification/x.md (requirements)
   (visible in MR)         + docs/decisions/<NNNN-slug>.md (decisions, AD-NNNN)
                           + docs/design/x.md       (architecture + design, de-tasked)
                           Move docs/wip/{specs,plans} → docs/archive/    (raw)
                           docs/wip/ now empty (when no work is held as accepted debt) → WIP-gate green
```

The durable records **persist in `docs/`** regardless of merge strategy
(merge-commit, rebase, or squash) — they are never deleted, so nothing valuable
is lost under any policy. The raw, as-is artifacts live in `docs/archive/`;
their pre-gardening edit history lives in git.

## 5. WIP-gate (CI review gate)

**Collaborative mode only.** In private mode `docs/wip/` is gitignored, so
`git ls-files docs/wip/` is always empty and the gate is a no-op.

The gate has two layers (AD-0002): a host-agnostic **detector** (`wip-gate.sh`)
that exits non-zero and lists the ungardened files when tracked `docs/wip/` is
non-empty, and a host-specific **wrapper** that surfaces the result as a
**blocking review thread**.

- **Green = gardened.** Gardening is the act that empties `docs/wip/`, when no
  work is held as accepted debt.
- **Resolve by gardening or accepting the debt.** The thread auto-resolves when
  a later push empties `docs/wip/`. The override — "accept the debt" — is
  self-serve but must be made visible to approvers (explicit reason + a durable
  marker), so the standing approval requirement, not a silent dismiss, holds the
  line.

The gate does **not** run gardening — it only enforces that gardening happened.
Gardening is triggered as a wrap-up step (§6).

The `gardenpowers` plugin runs a narrower check earlier, in the session: its
`sdd-wip-gate` pre-tool hook denies a shell command that contains `gh pr create`
or `glab mr create` while the branch adds work under `docs/wip/`. It counts only
the files added by commits that no other remote branch holds, so working memory
that is already on the default branch, a `develop` branch or the `upstream` of a
fork does not block the request; reporting that stays the job of the CI gate.
The hook exists only in the plugins for Claude Code and Copilot CLI, because
`upskill add` does not install hooks. It does not check `git merge`.

## 6. Gardening: the operation

**Trigger.** Gardening is an **invokable skill**, and the lifecycle rule wires
it into branch wrap-up ("finishing a branch includes running gardening before
merge"). The WIP-gate is the backstop if it is forgotten.

It runs **before the PR lands**, after green tests, because that is when
as-built can be checked. Useful durable records are captured earlier during
design and planning; this does not invoke gardening before implementation. Those
records carry explicit proposed or unimplemented status until code and tests
establish the behavior. Gardening reconciles them in place rather than
duplicating them.

**As-built, lightly (load-bearing).** Because code + tests are authoritative,
the records must describe what was **built**, not what was planned. But in
collaborative mode the spec/plan were tracked and updated on the branch as the
work proceeded, so they are already close to as-built. Gardening therefore does
a **light reconciliation**: skim each record against the merged code + tests,
fix obvious divergences, and **flag** uncertain ones for human confirmation —
not a rebuild.

**The flow:**

```text
1. Triage      Per topic: is this new, or does it touch existing records?
2. Route       spec → requirements (docs/specification); plan → architecture + detailed design (docs/design); decisions → docs/decisions; informative notes → docs/technotes.
3. Filter      Drop the ephemeral: TDD task ceremony, step-by-step plan
               mechanics, code snippets (point to code), verbatim requirements.
4. Decorate    Format so each part's nature is obvious; stamp stable AD-NNNN ids
               on decisions where the project uses them; keep close to the
               Superpowers prose and order.
5. Reconcile   Light review vs. merged code + tests; flag divergences.
6. Rewrite     Edit superseded pieces in place (§8); never deprecate-and-replace.
7. Archive     Move this feature's raw spec/plan to docs/archive/; other
               docs/wip/ files stay → gate green once docs/wip/ is empty.
```

Before collaborative archival, inspect every selected destination and its
parents. An existing destination (including a dangling symlink) or a symlink
parent stops archival for the whole selected pair: preserve both sources and
existing archives, stage no archive paths, and report the conflict.

Collaborative archival handles each selected file according to its Git state:
tracked files use `git mv`; copied, untracked files use a normal move followed
by `git add -- <archive-path>` for that file alone. The gardener preserves the
raw bytes and stages no unrelated working memory. Private working memory is left
in place without archival or staging.

### 6.0 Execution — delegated to the `sdd-gardener` subagent

Gardening is context-heavy (it reads the spec/plan, the merged code + tests, and
the existing `docs/` records), so the `sdd-gardening` skill (SKILL.md)
**dispatches its co-located `sdd-gardener` subagent (AGENT.md)** rather than
running inline — keeping the main session's context lean.

- **Inputs handed to the subagent:** the required absolute `worktree` root; the
  `docs/wip/` spec + plan with paths relative to that root; pointers to the
  merged code + tests; the existing `docs/` records (for the consistency
  engine); and — **only when the current session still holds it** — the
  brainstorming discussion (which carries the considered-options/rationale
  directly). When gardening runs in a later/separate session, the subagent works
  from the durable artifacts; the cross-session gap is covered by
  capture-at-source (§10), never by transcript mining.
- **Return contract — a summary with references, never raw content:** records
  created/edited (paths, plus `AD-NNNN` ids where the project uses them),
  divergences flagged during reconciliation, and open offers needing a human
  (create a requirement? update system architecture?). The main session keeps
  the summary and `Read`s the actual files only when needed.
- **Scope:** one `sdd-gardener` subagent per feature — the route → reconcile →
  rewrite chain shares state on the records, so splitting risks incoherent
  edits. Parallel gardening across many features is a future scale option, not
  now.

### 6.1 Format precedence (format-tool-agnostic — defaults, not mandates)

The skillset never hard-depends on an **output tool** (markspec, adr-tools, …).
Format is chosen per record type:

- **`specification/` and `design/`** — these derive from a Superpowers source
  document. If a project tool enforces a format (e.g. a markspec entry type for
  requirements), conform; otherwise **mirror the Superpowers source** — stay
  close to its prose voice and chapter order, minimal transformation.
- **`decisions/`** — decisions have **no Superpowers source shape** (Superpowers
  emits no ADR). If a tool enforces one (adr-tools / markspec), conform;
  otherwise use the **§7 record template** (MADR-minimal) as the default shape.

A more specific project rule always wins (instruction priority: _user/project
rules > skills_). There is no "no-framework fallback" — the source is always a
Superpowers spec/plan (see the scope note in §11).

What never yields is the **content contract**: the required substance
(requirements, considered options, decision, consequences; interfaces,
relationships, verification) and the trace links (`Satisfies:`, ids) must be
present regardless of which format carries them. Only the layout defers.

### 6.2 Requirements (EARS default, markspec-agnostic)

Requirements in `docs/specification/<feature>.md` are written in **standard
EARS** by default (ubiquitous / event-driven / state-driven / optional /
unwanted). If markspec is installed and instructs, gardening defers to it
(markspec entries, stamped ids, `fmt`/`check`). The skill must work with **or
without** markspec.

When a decision or design traces to **no** existing requirement, gardening
surfaces the gap and **offers** to record one — it never auto-generates
silently, and never hand-writes or forges an id.

### 6.3 Decisions (records, AD-NNNN, edit-in-place)

Decisions are split into `docs/decisions/<NNNN-slug>.md` — standalone records,
because decisions are the most cross-referenced, longest-lived, cross-feature
artifact a feature produces; a feature's spec is the wrong container for
something that spans features. Each decision is a decorated section with a
globally-unique, greppable `AD-NNNN` id, so requirements and tests can reference
a specific decision. Each decision is its own file,
`docs/decisions/<NNNN-slug>.md`, with an in-doc heading `# AD-NNNN: Title`. See
§7 for the template.

### 6.4 Project-doc consistency pass (flag-first)

After reconciling the durable `docs/` records (§6, steps 5–6), gardening makes
one more pass over the project's **human-facing docs** — the READMEs,
`AGENTS.md`/ `CLAUDE.md`, `CONTRIBUTING`, and `NOTICE(S)` — to keep them honest
with the as-built code. It is **bounded and flag-first**:

- **Bounded by a diff-gate.** From the feature's code+test diff, gardening
  derives the _changed surface_ (commands, paths, counts, capabilities, flags,
  new dependencies) and only examines the canonical docs that reference it. It
  never audits the whole repo and never re-flags pre-existing drift unrelated to
  the feature — cost scales with the feature's doc-observable surface, not the
  repo.
- **Flag, never edit.** Gardening **surfaces** drift in its digest (stale facts
  under `divergences:`, policy/legal under `offers:`) and leaves the human to
  apply the fix. It does not autonomously rewrite a human-facing doc. The reason
  is load-bearing: a stale-looking fact may be _intended behaviour the code got
  wrong_ (the spec/code conflict, not the doc), and policy/legal text
  (`CONTRIBUTING` rules, `NOTICE(S)` attribution) is human-authored — code is
  not its source of truth. This is the same boundary §6 draws for
  system-architecture docs, extended to all human-curated docs.
- **Two drift shapes.** A **stale reference** (a doc names something the code
  refutes — a renamed command, a wrong count) and an **omission** (the feature
  adds a vendored/third-party dependency absent from `NOTICE(S)`, or a
  user-facing capability absent from a README feature list). Both are flagged.

This pass surfaces feature-related drift before the PR lands without the
gardener overwriting human intent. Forward-looking material in durable records
is clearly marked; gardening reconciles it against code and tests without
presenting unbuilt behavior as shipped.

### 6.5 Lasting references

Code, tests, fixtures, and durable documents cite useful durable records
directly. For example, an accepted retry-budget decision can be recorded before
coding in `docs/decisions/0007-retry-budget.md`, with "Accepted; not
implemented" stated explicitly. Its implementation comment can then refer to
that durable path. An obvious loop condition needs no separate decision record
or citation.

Working memory may cite other working memory or durable records. Lasting
artifacts do not cite WIP content, including directory-level citations. Naming
`docs/wip/` to explain the lifecycle is a directory convention, not a citation
to temporary rationale. Existing historical citations in the archive are
preserved. Literal path strings in rejection tests or simulated examples are not
dependencies on WIP. A fixture comment that relies on actual working rationale
still is.

The lifecycle rule applies this policy during design, planning, implementation,
and review. Before archiving, the gardener inspects tracked and non-ignored
untracked lasting files, including new records and citations to other features'
WIP, across prose, inline code, Markdown links, fixtures, and source comments,
including relative links and project-specific WIP paths. It reports blocking
callers and targets under `references:` and leaves the assigned pair in place.
The dispatcher establishes the appropriate durable target or local explanation
through the normal implementation/review flow; the gardener does not
automatically rewrite callers or substitute archive paths. This check is
separate from the feature-scoped project-doc consistency pass.

The gardener also runs available repository documentation/path checks before
returning, after archive when applicable, and reports results under `checks:`.
Failure prevents completion. Path-existence checks cannot enforce the lifecycle
policy alone: temporary targets can exist and still be unsuitable dependencies.
No new general-purpose link checker is introduced by this policy.

## 7. Output contract — minimal, git-backed templates

Minimal, git-backed, standards-aligned. Metadata git already holds (author,
date, status-history, version) is **omitted**; only the non-git-derivable trace
footer stays. Semantic implementation status is explicit when content is
proposed or unimplemented; git history does not establish that distinction.
Grounded in MADR 4.0 (all metadata optional; spine = context → options →
outcome), arc42 (all sections optional; black-box-before-white-box progressive
discovery), and EARS for requirement phrasing. The record template is the
**default shape for decisions** (which have no Superpowers source); for `spec`/
`design` these serve as a **content checklist**, not a reformatting target
(§6.1).

**Decision record** — `docs/decisions/<NNNN-slug>.md` (one decision per file):

```markdown
# AD-0007: Use gRPC for inter-process communication

**Context.** <2–3 sentences: the forces and problem.>

**Options.** gRPC; raw sockets + custom protocol; D-Bus.

**Decision.** Chose **gRPC**, because <deciding reasons — as actually built>.

**Consequences.** Good — <easier>. Bad — <cost / harder>.

Satisfies: REQ-0042 · Related: [AD-0003](0003-some-slug.md)
```

`AD-NNNN` is globally unique (gardening scans existing ids and increments).
Compact bold labels keep the record scannable; the `# AD-NNNN: Title` heading is
the navigable anchor. "Options" is optional — omit when none were recorded
rather than fabricating alternatives.

**Spec** — `docs/specification/<feature>.md`:

```markdown
# <feature>

## Purpose & scope

<1 paragraph.>

## Requirements

<EARS requirements (or markspec entries when installed).>

## Decisions

<Links to the relevant docs/decisions/ AD-NNNN, not restated here.>

---

Satisfies / trace footer as applicable.
```

**Design (SDD)** — `docs/design/<feature>.md` (from the de-tasked plan):

```markdown
# <feature / component name>

## Architecture (feature)

<The feature's own components, boundaries, and where it sits relative to other
components. System-wide architecture is out of scope — see §9.>

## Building blocks

<Components this feature adds/changes — black-box first: name + responsibility.>

## Interfaces

<Provided/required contracts: signatures, message schemas, API/IPC surface.>

## Relationships & runtime

<Dependencies and the key interaction or data flow. Sequence sketch if non-trivial.>

## Design concepts

<Module architecture, bounded context(s), DDD strategy/tactics, cross-cutting
patterns, error handling. Link decisions (records) — do not restate.>

## Verification

<Link to the tests that exercise this.>

---

Satisfies: REQ-0042 · Decisions: [AD-0007](../decisions/0007-ipc-transport.md) · Code: `src/...`
```

**Audit note.** ASPICE auditors sometimes want a visible change record. Default
stays git-backed (minimal); a project that needs it may add an optional in-doc
changelog, kept out of the default template.

## 8. Consistency: edit in place, do not deprecate

Gardening maintains **living records**. When a new spec changes a
previously-recorded decision or design, gardening **edits the existing record**
so it stays consistent with current reality — it does **not** mark the old one
deprecated and create a superseding one. A new file/record is created only for a
genuinely new topic. This is a deliberate departure from immutable-MADR
supersession, consistent with the guiding principle (§1): documentation
describes the current system. Decision history is preserved by the record's git
history and the raw in `docs/archive/`; editing in place also keeps
cross-references stable.

**The consistency engine (the hard part).** To edit the right record, gardening
must first **locate** it, then decide **edit vs. new**:

1. **Trace links (the spine, deterministic).** An existing `REQ-NNNN`/`AD-NNNN`
   the spec references, or the feature/topic slug, points directly at the file.
2. **Topic / feature-slug match.** Same feature → same `spec`/`design`; a
   decision's topic → candidate `decisions/` file.
3. **Search safety-net.** Where a link nails it, edit in place; where it is
   ambiguous or looks new, **propose candidates and let the human confirm**
   edit-vs-new. Never silently create a duplicate or silently overwrite.

## 9. System architecture boundary

Gardening is feature-scoped, so `docs/design/<feature>.md` carries the
**feature's own architecture** (its components, boundaries, interfaces).
**System architecture** (ASPICE SWE.2) — the holistic, cross-feature view —
stays **human-curated** and is never auto-edited. Gardening **links** to the
relevant system-architecture doc, and when none exists for the area, **offers to
create** one (human-reviewed). The spec/decisions/design trail is the raw
material from which system architecture is composed.

## 10. Recovery & continuity

In collaborative mode, a new session has full prior context trivially: the
durable records in `docs/` (distilled, current) plus the raw in `docs/archive/`
(as-is). The records' git history holds the edit-by-edit evolution as a bonus —
not load-bearing. In private mode only the `docs/` records persist; the raw is
local and not recoverable cross-session.

**Capturing alternatives at the source.** Considered options are the richest
decision rationale, but the Superpowers spec often omits them (they live in the
brainstorming dialogue). Rather than mine ephemeral transcripts (rejected as too
complex — §13), the lifecycle rule nudges spec authoring to **record an
"Alternatives considered" section + trace links** when the spec is written, and
captures accepted decisions in their durable homes as they emerge. If considered
options are still absent, gardening records "alternatives not documented" —
never fabricates.

## 11. Packaging

Three installable items plus a CI script, all targeting Superpowers
specifically, and one plugin-only hook that checks tracked `docs/wip/` with or
without Superpowers:

- **`sdd-working-memory-lifecycle` (RULE.md)** — the always-on guardrails: where
  working memory lives, the mode switch, the WIP-invariant, edit-in-place living
  records, the durable taxonomy, the trigger wiring (finishing a branch runs
  gardening), early durable capture with explicit implementation status, and the
  lasting-reference policy. Ships the WIP-gate CI script as a resource.
- **`sdd-wip-gate` (HOOK.md)** — the pre-tool hook of the plugin (§5): it denies
  the command that opens a pull request or a merge request while the branch adds
  work under `docs/wip/`.
- **`sdd-gardening` (SKILL.md)** — the on-demand procedure (§6): it **dispatches
  the co-located `sdd-gardener` subagent (AGENT.md)** (§6.0) and surfaces its
  summary to the user. The operation is referred to as "gardening" throughout
  this note.
- **`sdd-gardener` (AGENT.md)** — the subagent that does the work: triage →
  route → filter → decorate → reconcile → rewrite → archive, with the
  consistency engine (§8), format precedence (§6.1), and system-architecture
  boundary (§9) inside it. Fixed return contract (§6.0): a summary with
  references, never raw content.

**Scope & seam.** Both items target **Superpowers** specifically — consistent
with metapowers' charter: it extends **Superpowers**, not spec-kit / BMAD. Only
**step 1 — reading the source working memory** — is framework-specific;
everything downstream (route → filter → decorate → reconcile → record format,
the consistency engine, the format-tool-agnostic output) is framework-neutral.
The neutral name `sdd-gardening` leaves room to support another source framework
later by swapping the source-reading step — not by rewriting the skill. We are
**not** building that abstraction now (YAGNI).

### Resolved (ratified 2026-06-05)

1. **WIP-gate override mechanism** → a blocking-but-resolvable review thread;
   override is "accept the debt", visible to approvers
   ([AD-0002](../decisions/0002-gardening-gate.md)).
2. **Working-memory path** → `docs/wip/` (raw retired to `docs/archive/`); the
   rule redirects any upstream `docs/superpowers/*` authoring into `docs/wip/`
   ([AD-0001](../decisions/0001-working-memory-location-and-mode.md)).
3. **Default mode** → collaborative (tracked), private via gitignore opt-out
   ([AD-0001](../decisions/0001-working-memory-location-and-mode.md)).

## 12. What survives from earlier drafts

These were settled and remain: tracking working memory on the branch; the
add-then-keep mechanism (durable records persist, never deleted); the WIP-gate;
mode-adaptive via gitignore; edit-in-place living records; minimal git-backed
templates; tool-agnostic defaults.

## 13. Rejected alternatives

- **Keep specs gitignored + copy durable content out.** Defeats collaboration
  and loses the raw rationale entirely. Rejected (private mode remains available
  as an explicit per-project choice).
- **Add-then-delete (prune the raw, recover only from history).** Required a
  no-squash merge policy and made recovery depend on fragile git archaeology.
  Rejected in favour of keeping the raw in `docs/archive/`.
- **Fan-out into separate per-decision ADR files _and_ separate SDD files.**
  Considered, then simplified: decisions are split into `decisions/` (because
  they are cross-cutting), but a feature's requirements stay together in one
  `specification/` document and its architecture + design in one `design/`
  document — rather than shattering each feature across many files.
- **Transcript recovery of considered options.** Mining the brainstorming
  transcript to recover alternatives — rejected as too complex (session
  identification, client-specific formats, fragile). Replaced by capturing
  alternatives at the source (§10) with an honest-gap floor.
- **Permanently tracked specs mingled with `docs/`.** Reintroduces shadow-SSOT
  drift. Rejected; gardening transforms working memory into curated records and
  archives the raw.
- **Source-framework-agnostic skillset (ingest spec-kit / BMAD / etc.).**
  Considered, deferred. Off-charter (metapowers gardens **Superpowers** working
  memory, not other frameworks' source artifacts) and speculative (YAGNI).
  Mitigated by isolating the source-reading step as a clean seam (§11) so
  generalization later is a swap, not a rewrite. Note: format-tool agnosticism
  (markspec/adr-tools/EARS) is _kept_ — that is a different axis.
