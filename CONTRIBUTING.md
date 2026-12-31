# Contributing to metapowers

For org-wide guidelines — AI policy, commit messages, pull request workflow,
code review, issue model, and documentation style — see the
[driftsys contributing guide][org-contributing] and [process][org-process].

This file covers what is specific to the metapowers repository.

[org-contributing]: https://github.com/driftsys/.github/blob/main/CONTRIBUTING.md
[org-process]: https://github.com/driftsys/.github/blob/main/PROCESS.md

## Reporting issues

Open bugs and feature requests at
<https://github.com/driftsys/metapowers/issues>.

## What metapowers contains

metapowers is a **source registry** for AI-assistance content, distributed via
[upskill](https://github.com/driftsys/upskill). It contains four kinds of items
plus bundle manifests:

| Kind   | Entrypoint      | Purpose                                   |
| ------ | --------------- | ----------------------------------------- |
| Skill  | `SKILL.md`      | On-demand procedural content              |
| Rule   | `RULE.md`       | Always-on behavioural guidance            |
| Agent  | `AGENT.md`      | Standalone subagent specialist            |
| Hook   | `HOOK.md`       | Client hook, delivered by plugins only    |
| Bundle | `*.bundle.yaml` | Curated set of items distributed together |

See the [upskill format spec][format-spec] for the on-disk contract.

[format-spec]: https://github.com/driftsys/upskill/blob/main/docs/format-spec.md

## Repository layout

```text
metapowers/
├── skills/                   # SSOT items and bundle manifests
│   ├── <name>/
│   │   ├── SKILL.md          # or RULE.md, AGENT.md or HOOK.md
│   │   └── ...               # optional supporting resources
│   └── <name>.bundle.yaml    # bundle manifests live alongside items
├── packed/                   # generated bundle plugins (upskill pack)
├── plugins/                  # the upskill plugin, packed by the upskill release
├── .claude-plugin/           # Claude Code marketplace file
├── .github/plugin/           # Copilot CLI marketplace file
└── docs/                     # reference documentation
```

## Dev setup

You need:

- **[just]**: command runner
- **[upskill]**: for `lint`, `fmt`, and `new` commands
- **[prim]**: formatter and linter for Markdown, YAML, JSON and whitespace
- **[git-std]**: commit linting, hooks, and version bumps

```bash
# Clone
git clone https://github.com/driftsys/metapowers.git
cd metapowers
./bootstrap          # post-clone setup
```

[just]: https://github.com/casey/just
[upskill]: https://github.com/driftsys/upskill
[prim]: https://github.com/driftsys/prim
[git-std]: https://github.com/driftsys/git-std

## Authoring workflow

### Create a new item

```bash
upskill new skill <name>     # scaffolds skills/<name>/SKILL.md
upskill new rule <name>      # scaffolds skills/<name>/RULE.md
```

### Validate before commit

```bash
just fmt                     # format Markdown and config files (prim fmt + upskill fmt)
just lint                    # check formatting and lint (prim fmt --check, prim lint, upskill lint)
just verify                  # commit lint + lint + tests — run before PR

upskill lint                 # validate items against the format spec
upskill lint --strict        # CI mode (warnings become errors)
upskill fmt                  # canonicalise YAML frontmatter
```

`just fmt` / `just lint` run `prim` over the whole tree except the paths in
`.primignore`. Item content under `skills/` and `bundles/` is validated and
formatted via `upskill`.

A change under `skills/` can change the generated plugins in `packed/` and the
two marketplace files. Regenerate them with the upskill release that
`UPSKILL_VERSION` names in `.github/workflows/ci.yml`, and commit the result in
the same pull request:

```bash
upskill pack --all --force --out packed --catalog .
```

To change `UPSKILL_VERSION`, also regenerate `plugins/` from the upskill source
at the same release. The section "Release" of the
[upskill contributing guide](https://github.com/driftsys/upskill/blob/main/CONTRIBUTING.md#release)
has the command.

`pack` deletes no plugin directory. When a bundle leaves `skills/`, delete its
two directories in `packed/` yourself. In the same way, delete an old directory
in `plugins/` when the upskill plugin gets another name.

## Project philosophy

metapowers commits to a specific stance:

1. **The code and its tests are co-equal sources of truth.** Code without tests
   is unverified. Tests without code are wishes. Together they are the SSOT.

2. **Requirements and architecture are documentation, not source of truth.**
   They exist so humans can understand and evolve the system. When documentation
   and code+tests diverge, the code+tests win and the documentation is updated.

3. **TDD discipline is non-negotiable.** Not for code quality alone — for
   hallucination prevention. The red-green-refactor cycle prevents AI
   implementations from claiming success on tests that never ran.

4. **Specs are working memory, not durable artifacts.** Superpowers specs and
   plans live in `.scratch/superpowers/` (gitignored). Durable engineering
   records are extracted into `docs/` only when they carry value beyond the
   implementation session.

5. **metapowers is spec-first, not spec-as-source.** It _is_ spec-driven — the
   Spec → Plan → Code flow from Superpowers is the _spec-first_ level of SDD:
   the spec is a transient step toward the code, not its master. What it rejects
   is the _spec-as-source_ level (Tessl; spec-kit's regenerate-from-spec
   rhetoric) and BMAD's docs-as-authority — anywhere the spec outranks the code.
   _"Tests are the spec. Code is the implementation. Documentation describes
   both."_

When proposing skills or rules that contradict this stance — for example,
content that treats markdown design docs as contractual or specs as
authoritative — those changes will not be accepted.

## Pull requests

Single PR = item + tests/examples + updated documentation together. Follow
Conventional Commits — `feat`, `fix`, `refactor`, `docs`, `chore`. Imperative
mood.
