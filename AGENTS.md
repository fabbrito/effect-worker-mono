# effect-worker-mono

A Cloudflare Workers monorepo on Effect v4: one set of schemas and contracts behind a REST API, a
React app over RPC, a CLI and an MCP server. How it is built lives in `docs/DESIGN.md`; the
Cloudflare CLI's ground rules in `docs/CLOUDFLARE.md`.

**Write terse.** Sacrifice grammar for concision — prose, comments, commits, this file.

## Defer

Defer building until needed; revise decisions as issues surface.

Exempt from deferral — decide before the code lands. The test is reversibility cost, not importance:
an important decision that stays cheap to reverse still defers.

- durable storage shapes — tables and migrations in `packages/db`
- published contracts — the HTTP and RPC definitions in `@repo/contracts`, which every client reads
- boundaries later code assumes — package dependency direction, layout, naming

## Effect v4 is read from source

Effect v4's web docs and most of what a model remembers are v3, or an older v4. Before an Effect API
whose current shape you are not certain of, the effect-v4 skill: the installed package is the truth.

## Cloudflare is the maintainer's to run

Anything that authenticates to Cloudflare or acts on a remote resource is run by the maintainer,
never by an agent. Agents write the code and hand over the command.

Formatting, linting, typechecking, tests, type generation, migration generation, local dev servers
and anything `--local` reach nothing and stay agent work. Deploys, secrets, remote resources, a
database past the local ones, and anything spending money never leave the maintainer's hands.

An agent writes workflows; secrets, rulesets and repository settings are the maintainer's
(`docs/REPOSITORY.md`), and so is the merge.

The split is in the tool, so it is read rather than remembered. `package.json` scripts reach the
local machine at most, except an app's `deploy` and a migration aimed at a remote `DATABASE_URL`.
The `Makefile`'s header names the targets an agent runs; the rest are the maintainer's.

## Guardrails

- Credentials and account ids never enter git — env, or a file `.gitignore` already covers. A
  carrier gets its pattern before it holds one.
- A disclosure is what no later commit undoes.

## Comments earn their keep

A comment carries knowledge from outside the code it sits on: why this choice, what breaks
otherwise, the gotcha an API hides. Narration of the code below it goes stale and dies. One line
where one line does.

## Promote what spans

Where knowledge lives, in order: `code > comments > docs > README`. Moving right raises altitude;
write at the lowest level that holds the knowledge.

Knowledge local to one file lives in a comment. Knowledge that spans files, packages or systems gets
promoted. A comment explaining another package is already a doc in the wrong place.

| Where                | Holds                                                                         |
| -------------------- | ----------------------------------------------------------------------------- |
| `docs/DESIGN.md`     | how the system is built — package flow, composition, where code goes          |
| `docs/CLOUDFLARE.md` | the Cloudflare CLI and local dev — what the platform does not confess         |
| `docs/REPOSITORY.md` | the GitHub settings the workflows assume — Actions, ruleset, security         |
| `AGENTS.md`          | how to work here — the process an agent follows, never facts about the code   |
| a package's README   | that package — its layout, how to extend and test it; read before changing it |
| `README.md`          | orientation — what is here, setup, where the docs are                         |

A settled decision the project still lives under a year from now goes to `docs/adr/` when the first
one lands — what was chosen, what it costs, what reverses it, no paths or symbols. Domain vocabulary
goes to `docs/CONTEXT.md` when the first term needs pinning.

Contradicting a row is allowed. Doing it quietly is not — name the line, and say which of the two
you would change.

**AGENTS.md is not a knowledge base.** The test: a rule that survives the code being rewritten is
process, and stays. A rule that stops being true when the code changes was a doc all along.

## The hidden contract

`.tmp/` holds plan-internal material — plans, handoffs, session scratch — and may go stale. Nothing
in `docs/`, a README, a commit or the code references it: they stand alone and publishable.

## Tests bite

A test proves the part under test and fails when that part breaks.

Work outward. Never inward.

| Where        | Mechanism                                  |
| ------------ | ------------------------------------------ |
| Happy path   | **assert** at runtime — crash loud on exit |
| Edges        | tests                                      |
| The specific | regression test the exact bug, once found  |

A query is tested against real PostgreSQL, in a disposable container with a database per test —
never a shared or remote one. A Worker is tested through its `fetch` entry.

## The commit gate

Lanes come from copies of `fabbrito/repokit`'s templates, owned here: lefthook grades the staged set
on commit, make the whole tree. A lane lives in both. This repo's own jobs sit beside the templates'
— never under a template's job name, the extended one wins. The TS lanes are `package.json`'s, which
make delegates to: one definition, two entries.

Tools are pinned in mise; JS tools by `bun.lock`. Hooks and make put mise's tools on `PATH` and fail
without mise — never fall back to a system copy, never `lefthook run` by hand.

A file no lane matches is never formatted or linted, so a new kind of file means a lane. Tests are
not a lane: they need Docker, so they gate in CI and before you commit, by hand.

## Commits

- Never a red tree: every commit passes formatting, lint, typecheck and tests.
- `type(scope): subject`, scopes from `.config/commitlint.config.mjs`, which grades the shape — a
  rule changes there, never in prose here. Subject-only by default; cut every word the diff already
  says.
- AI co-authored: `Co-Authored-By:` naming the model. Never a session link — history is permanent.
