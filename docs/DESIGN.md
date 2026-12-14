# Design

How the monorepo is built: what each package owns, which way dependencies point, and where new code
goes. The built shape wins; this document catches up.

## Packages

Dependencies point one way: apps → shared packages → `@repo/domain`. A package never imports an app,
and `@repo/domain` imports no other workspace.

```
@repo/domain     types, branded schemas, errors
@repo/db         Drizzle schema, query programs, Database tag      → domain
@repo/contracts  HTTP and RPC API definitions                       → domain
@repo/cloudflare Effect Worker adapter and typed bindings           standalone
@repo/ai         schema-validated AI operations and their evals     standalone
@repo/ui         React controls, component CSS, design tokens       standalone
apps/*           composition roots, handlers, live layers           → the above
```

## Imports

- Shared packages are `@repo/*`, resolved by TypeScript path aliases to their `src/`.
- Inside a package, relative imports. Inside an app, `@/*`.
- An app's barrel never re-exports `@repo/*`: import from the package where it is used.

## Workers

`apps/api` (REST) and `apps/react-app/worker` (RPC) pick their live layers in `index.ts`.
`Worker.make` builds the router and handler layers once per isolate and gives each request a fresh
scope.

A REST handler or RPC procedure acquires its database connection after its input decodes, so a bad
request never opens one. Each call in an RPC batch owns its connection. Health and OpenAPI never
connect.

Only `api` and the RPC Worker touch the database. `mcp` and `cli` call the REST API through clients
derived from the same `WorkerApi` contract it implements. Queries ask only for the `Database`
service, so an entry point alone decides how services are provided.

## Bindings

`@repo/cloudflare`'s `makeCloudflare<Env>(() => env)` exposes `CloudflareEnv` — a
`Context.Reference` defaulting to the `cloudflare:workers` `env` — and selector accessors that need
no cast. A binding becomes yieldable and its failure typed:

```ts
import { makeCloudflare } from "@repo/cloudflare";
import { Effect } from "effect";

const { r2, hyperdrive } = makeCloudflare<Env>(() => env);

Effect.gen(function* () {
  const bucket = yield* r2((e) => e.BUCKET);
  const { connectionString } = yield* hyperdrive((e) => e.HYPERDRIVE);
});
```

## Queries

Parameterized Effect SQL lives in `packages/db/src/queries/` as programs needing the `Database`
service. A handler imports the program from `@repo/db/queries` and supplies the request's
`Database`. Schema changes, migrations and test fixtures: `packages/db/README.md`.

## UI

`packages/ui` owns reusable React controls, their CSS and the design tokens; apps import them from
`@repo/ui`'s explicit entry points. The React app owns page layouts and imports the UI SDK
stylesheet once, in `apps/react-app/src/styles.css`. React state over RPC is Effect Atom's.

## Where code goes

| Code                            | Location                                     |
| ------------------------------- | -------------------------------------------- |
| Domain types, branded schemas   | `packages/domain/src/schemas/`               |
| Domain errors                   | `packages/domain/src/errors/`                |
| Database tables (Drizzle)       | `packages/db/src/schema/`                    |
| Database migrations             | `packages/db/migrations/`, generated         |
| Reusable queries                | `packages/db/src/queries/`                   |
| PostgreSQL tests and fixtures   | `packages/db/test/`                          |
| HTTP endpoint definitions       | `packages/contracts/src/api/groups/`         |
| RPC procedure definitions       | `packages/contracts/src/rpc/procedures/`     |
| REST handlers and services      | `apps/api/src/{handlers,services}/`          |
| RPC handlers and services       | `apps/react-app/worker/{handlers,services}/` |
| Worker settings, bindings, vars | `apps/*/cloudflare.config.ts`                |
| Reusable controls, tokens       | `packages/ui/src/`                           |
