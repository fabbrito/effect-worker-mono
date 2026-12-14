---
name: effect-v4
description: >-
  Use when writing, debugging, or reviewing Effect v4 code in this repo — resolving an Effect API,
  verifying a signature or error shape, or finding idiomatic usage. Web docs and model memory are
  mostly v3 or an older v4; this skill points at the installed source so you read real
  implementations. Trigger on any uncertainty about an `effect` import, module, type, or subpath
  such as `effect/http`, `effect/rpc`, `effect/sql`, `effect/reactivity`.
---

# Effect v4 source reference

**Read the source, then write.** An Effect API whose current shape you are not certain of is looked
up before it is called: a grep costs less than a v3-flavoured guess. v4 lives in
`Effect-TS/effect-smol`; `Effect-TS/effect` is still v3.

## The installed package is the truth

`node_modules/effect` is the exact version the catalog pins (root `package.json`), and it ships its
source and its own agent docs:

| Need                          | Where, under `node_modules/effect/`                            |
| ----------------------------- | -------------------------------------------------------------- |
| How Effect wants to be written | `AGENTS.md` — the package's own guide; read it once a session  |
| A worked example by topic     | `ai-docs/src/<NN_topic>/` — runnable `.ts`, an `index.md` each |
| A root module's API           | `src/<Module>.ts` (`Effect`, `Layer`, `Schema`, `Context`, …)  |
| A subpath's API               | `src/<subpath>/` — `effect/http` is `src/http/`, and so on     |

```sh
rg "export (declare const|const|class|interface) <Name>" node_modules/effect/src
rg -l "<api>" node_modules/effect/ai-docs/src
```

`@effect/sql-pg` resolves from `packages/db/node_modules/@effect/sql-pg/`; the other `@effect/*`
packages from the workspace that depends on them.

## Deltas from v3 that recur

Confirm against source; each has bitten before.

- Services are `Context`: `Context.Service<Self, Shape>()("Id")`,
  `Context.Reference<T>("Id", { defaultValue })`. A service key is yieldable: `yield* Database`.
- Early v4 betas put http, rpc, sql and reactivity under `effect/unstable/*`; they are top-level
  subpaths now (`effect/http`, `effect/sql`). Code found elsewhere still uses the old paths.
- `SqlError` wraps a structured reason:
  `new SqlError.SqlError({ reason: new SqlError.UnknownError({ cause }) })`.
