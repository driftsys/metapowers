# AGENTS.md

Instructions for AI coding agents working in this repository.

## Project

metapowers is a **source registry** for AI-assistance content — skills, rules,
and bundles — distributed via [upskill](https://github.com/driftsys/upskill) to
Claude Code, GitHub Copilot, and opencode.

metapowers has no runtime of its own. It is content that upskill installs into
consuming repositories. This repo holds canonical SSOT (single source of truth)
items in the
[portable format](https://github.com/driftsys/upskill/blob/main/docs/format-spec.md);
per-client outputs are generated at install time.

metapowers extends [Superpowers](https://github.com/obra/superpowers) by adding
the engineering-documentation layer: it turns the working artifacts Superpowers
produces (specs, plans) into durable engineering records (requirements,
architecture, design, decisions).

## Project philosophy (load-bearing)

These five points are non-negotiable. Skills and rules in this registry MUST
align with them.

1. **The code and its tests are co-equal sources of truth.** Code without tests
   is unverified. Tests without code are wishes. Together they are the SSOT.

2. **Requirements and architecture are documentation, not source of truth.**
   They exist so humans can understand and evolve the system. When documentation
   and code+tests diverge, the code+tests win and the documentation is updated.
   Never the reverse.

3. **TDD discipline is non-negotiable.** Not for code quality alone — for
   hallucination prevention. The red-green-refactor cycle (write failing test →
   verify it fails → implement → verify it passes) prevents AI implementations
   from claiming success on tests that never ran. This is the single most
   important property metapowers preserves from Superpowers.

4. **Specs are working memory, not durable artifacts.** Superpowers' specs and
   plans live in `docs/wip/`. Durable engineering records are extracted from
   them into `docs/` only when they carry value beyond the implementation
   session.

5. **metapowers is spec-first, not spec-as-source.** It _is_ spec-driven: the
   Spec → Plan → Code flow inherited from Superpowers is the _spec-first_ level
   of SDD — the markdown spec is a transient step toward the code, retired to
   working memory once code+tests exist. What metapowers rejects is the
   _spec-as-source_ level (Tessl; spec-kit's regenerate-from-spec rhetoric) and
   BMAD's spec-anchored docs-as-authority — any point where the spec or its
   documentation outranks the code. The durable, executable spec is the test.
   The framing line is: _"Tests are the spec. Code is the implementation.
   Documentation describes both."_

If you find yourself writing content that suggests specs are authoritative, that
documentation drives implementation, or that markdown design docs are
contractual — stop. Those framings belong to other methodologies, not this one.

## Repository layout

```text
metapowers/
├── skills/                   # SSOT items and bundle manifests
│   ├── <name>/
│   │   ├── SKILL.md          # or RULE.md, AGENT.md or HOOK.md
│   │   └── ...               # optional supporting resources
│   └── <name>.bundle.yaml    # bundle manifests live alongside items
├── tests/                    # evals & tests (NOT distributed)
│   ├── spec/<name>/          # behavioural evals/specs, fixtures, results
│   └── e2e/                  # install round-trip tests
└── docs/                     # reference docs + gardened records; gitignored working memory (docs/wip/ convention)
```

`<item-root>` and `<bundle-root>` are both `skills/`. Items live in their own
directories (kind determined by entrypoint filename: `SKILL.md`, `RULE.md`,
`AGENT.md`, or `HOOK.md`). Bundle manifests are flat `*.bundle.yaml` files
alongside item directories. Tracked upstream: a future upskill release may allow
separating bundles into a sibling `bundles/` directory
([upskill#161](https://github.com/driftsys/upskill/issues/161)).

**Evals and tests live under `tests/`, never inside `skills/`.** `skills/` is
the distributable prod SSOT that upskill scans and renders to consumers — eval
scaffolding (scenario batteries, fixtures, results) does not belong in the
distribution registry. Put behavioural evals in `tests/spec/<name>/` and install
round-trip tests in `tests/e2e/`. This overrides the upstream
`evaluating-prompts` default of co-locating an `eval/` directory next to the
skill. Note: markdown under `tests/` is formatted by `prim` (it formats the
whole tree except the paths in `.primignore`), unlike `skills/**`, which is
excluded — run `just fmt` after editing.

## Conventions metapowers establishes in consuming repos

When metapowers content is installed in a downstream project, it establishes:

```text
docs/
├── specification/     # requirements
├── design/            # architecture — interfaces and components
├── decisions/         # decision records — normative, binding, traced
├── technotes/         # explanatory notes — informative, non-binding
├── wip/               # Superpowers working memory (specs, plans); tracked by default
└── archive/           # raw working memory retired here once gardened (never deleted)
```

Naming rules:

- **Decision records** (`docs/decisions/`): one decision per file, zero-padded
  four-digit numbering with a hyphenated slug
  (`0001-working-memory-location.md`), MADR-minimal; in-doc id `AD-NNNN` for
  greppable cross-reference.
- **Technotes** (`docs/technotes/`): slug only (`working-memory-lifecycle.md`);
  informative, non-binding.
- **Specifications** (`docs/specification/`): requirements with stable flat
  numeric IDs (`REQ-0142`); subsystem grouping happens via the file, not the ID.
- **Design** (`docs/design/`): architecture per unit; one description split by
  write-ownership (a hand-authored system file, a generated software file) —
  never separate `system/`/`software/` trees.

These names, the `docs/wip/specs/` + `docs/wip/plans/` split, and the
`docs/archive/specs/` + `docs/archive/plans/` split are the defaults. The
`sdd-gardener` agent uses them only where a project has no established
convention: when a project's `docs/` already uses another scheme (for example
bare-slug decision records with no `AD-` id, or dated files in a flat
`docs/wip/`), the gardener follows that scheme instead.

## Commands

```bash
just fmt                     # format Markdown and config files (prim fmt + upskill fmt)
just lint                    # check formatting and lint (prim fmt --check, prim lint, upskill lint)
just verify                  # commit lint + lint + tests — run before PR

upskill new skill <name>     # scaffold skills/<name>/SKILL.md
upskill new rule <name>      # scaffold skills/<name>/RULE.md
upskill lint                 # validate items against format spec
upskill lint --strict        # CI mode
upskill fmt                  # canonicalise YAML frontmatter
```

`just fmt` / `just lint` run `prim` over the whole tree except the paths in
`.primignore`. Item content under `skills/` and `bundles/` is validated and
formatted via `upskill lint` and `upskill fmt`.

## Workflow

Follow [CONTRIBUTING.md](CONTRIBUTING.md) for issue model, PR process, and
review flow.

**Agent-specific rules:**

- **Start from the issue.** Read the acceptance criteria, propose an approach,
  and wait for approval before authoring content.
- **One item per directory.** Each skill or rule gets its own directory under
  `skills/`. Do not bundle multiple items into one directory unless they share a
  name and represent a tightly-coupled set (see format spec §2.1).
- **Validate before commit.** Run `upskill lint --strict`, `prim fmt --check`
  and `prim lint` before submitting a PR. Generated content must pass all three.
- **Single PR = item + examples + docs.** Every pull request ships the authored
  item, any supporting examples, and updated documentation together.
- **Commits.** Use Conventional Commits — `feat`, `fix`, `refactor`, `docs`,
  `chore`. Imperative mood. One commit per PR.

## When authoring rules, skills, and agents

- **Rules** (`RULE.md`) constrain behaviour. Always-loaded standing instructions
  — what to always do or never do across an entire session.
- **Skills** (`SKILL.md`) teach a procedure. On-demand step-by-step content the
  main agent runs inline when its triggering condition fires.
- **Agents** (`AGENT.md`) are specialists. Standalone subagents the main agent
  dispatches to — define their tool surface, scope, and return contract.

For each topic, ask whether it warrants the **rule / skill / agent triple**. Not
every topic needs all three.

Use the meta-skills — don't freestyle:

- `superpowers:brainstorming` BEFORE authoring — resolve intent, scope, the
  triggering condition, and the failure mode the item prevents.
- `superpowers:writing-rules` for `RULE.md`.
- `superpowers:writing-skills` for `SKILL.md` — descriptions start with
  `Use when…` (triggering conditions only, never a workflow summary); bodies
  follow the SKILL.md template; RED-GREEN-REFACTOR is mandatory.
- `superpowers:writing-subagents` for `AGENT.md`.

PR descriptions explain the **concern** the item addresses — the problem, the
trigger, the failure mode — not just what the item contains.

Validate with `upskill lint --strict` and `upskill fmt` before commit.

Use the philosophy section above as the litmus test. If any item treats markdown
specs as authoritative, or bypasses TDD discipline, it does not belong in
metapowers.

<!-- git-std:bootstrap -->

## Post-clone setup

Run `./bootstrap` after `git clone` or `git worktree add`.
