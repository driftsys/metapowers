# metapowers

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Extend [Superpowers](https://github.com/obra/superpowers) with a structured
documentation framework. metapowers is a skills registry that turns engineering
artifacts into durable records.

## What metapowers is

metapowers is part of the [driftsys](https://github.com/driftsys) project. It
distributes skills, rules, and bundles via
[upskill](https://github.com/driftsys/upskill) to Claude Code, GitHub Copilot,
and opencode.

**The code and its tests are the source of truth. Requirements and architecture
are how humans understand and evolve the system. TDD is how we make sure the
truth stays trustworthy.**

metapowers extends Superpowers' TDD discipline by capturing useful decisions,
requirements, and design descriptions during development, then reconciling them
with code and tests before archiving specs and plans. Code and lasting
documentation reference durable records directly, so their rationale remains
available when working memory moves.

- **Skills** teach procedures: "to accomplish X, follow these steps"
- **Rules** provide always-on guidance: "never do X", "always check Y"
- **Bundles** curate collections for specific workflows

Content is authored once in canonical form, then distributed to consuming
repositories via upskill.

## Quick start

Requires [upskill](https://github.com/driftsys/upskill) **≥ 0.7.4** — earlier
versions do not install items' supporting resources (e.g. the
`sdd-working-memory-lifecycle` rule's `wip-gate.sh` CI script, added in 0.7.2)
and do not support a co-located agent keeping a divergent name (the
`sdd-gardener` agent lives in the `sdd-gardening/` directory; relaxed
co-location naming landed in 0.7.4).

```bash
# Install the full metapowers registry into your project
upskill add driftsys/metapowers

# Or install a single curated bundle (e.g. the metapowers baseline)
upskill add driftsys/metapowers metapowers
```

The metapowers baseline requires Superpowers and the `metapowers-core`,
`delegation-policies` and `gardenpowers` bundles. The `metapowers-core` bundle
installs the scope-discipline and international-english rules alone, without
Superpowers.

See the [upskill documentation](https://driftsys.github.io/upskill/) for more
commands.

## Bundle plugins (experimental)

The marketplace of this repository also lists one plugin for each of these
bundles, for Claude Code and for Copilot CLI: `metapowers`, `metapowers-core`,
`delegation-policies`, `diagrampowers` and `gardenpowers`. `upskill pack`
generates them from `skills/` into `packed/`, and CI fails when the committed
output differs from a new run. The `superpowers` bundle only points at
third-party plugins and has no plugin of its own.

A plugin holds the skills, agents and hooks of its bundle. When the bundle has
rules without a path scope, the plugin also gives each of them to the model
through a hook at session start and at subagent start. The hook needs no upskill
on your `PATH`. It prints nothing for a rule that the project or your home
directory already holds as a file. A plugin cannot install another plugin, so
the `metapowers` plugin does not install Superpowers: its `metapowers-plugins`
skill lists it, and you install it separately. Plugin output is experimental in
upskill until a smoke test in both clients passes.

The `gardenpowers` plugin also has a pre-tool hook, `sdd-wip-gate`. It denies a
shell command that contains `gh pr create` or `glab mr create` (or the `new`
alias of either) while the branch adds working memory under `docs/wip/`, and it
names the `sdd-gardening` skill in the denial. Files that another remote branch
already holds, such as the default branch, do not count. `upskill add` does not
install hooks, so only the plugin has this check.

```bash
# Claude Code
claude plugin marketplace add driftsys/metapowers
claude plugin install metapowers@metapowers

# Copilot CLI
copilot plugin marketplace add driftsys/metapowers
copilot plugin install metapowers@metapowers
```

## upskill plugins

This repository publishes a plugin named `upskill` for each client: one for
Claude Code and one for Copilot CLI. Each plugin is the upskill integration for
that client. It gives you the upskill skills, such as `/upskill:writing-rules`
and `/upskill:managing-content`. When a session starts, it prints the command
that installs the `upskill` CLI if the CLI is missing (normally once a day), and
otherwise reports the available updates:

- In Claude Code, the plugin runs `upskill update --notice`. The user sees the
  line at the start of the session, once for each set of updates, and the agent
  receives it.
- In Copilot CLI, only the agent receives the line, so the plugin asks the agent
  to tell the user. It runs `upskill update --notice --repeat`, so the line is
  given at every session start until `upskill update` runs.

The skills load without the CLI, but many of their steps run `upskill` commands.
The update report needs upskill on your `PATH`: 0.9.0 or later in Claude Code,
and 0.9.1 or later in Copilot CLI. With an older binary the Copilot CLI plugin
prints nothing.

The sources are maintained in
[driftsys/upskill](https://github.com/driftsys/upskill) under `skills/`. The
copy in `plugins/` of this repository is generated by `upskill pack`.

```bash
# Claude Code
claude plugin marketplace add driftsys/metapowers
claude plugin install upskill@metapowers

# Copilot CLI
copilot plugin marketplace add driftsys/metapowers
copilot plugin install upskill@metapowers
```

## Documentation

- [CONTRIBUTING.md](CONTRIBUTING.md) — How to contribute skills, rules, and
  bundles
- [docs/](docs/) — Reference documentation
- [Superpowers documentation](https://github.com/obra/superpowers)
- [upskill documentation](https://driftsys.github.io/upskill/)

## Community

See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) for our community standards.

## License

MIT

<!-- git-std:bootstrap -->

## Post-clone setup

Run `./bootstrap` after `git clone` or `git worktree add`.
