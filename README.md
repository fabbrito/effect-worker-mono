# Effect Worker Monorepo

A full-stack TypeScript monorepo built on [Effect](https://effect.website) v4 and Cloudflare
Workers. One set of schemas and contracts powers a REST API, a React app talking to its Worker over
RPC, a CLI, an MCP server, and schema-validated AI operations. It's meant as a reference setup for
new Effect projects, for people and coding agents alike.

Started from [backpine/effect-worker-mono](https://github.com/backpine/effect-worker-mono).

## What's inside

| Effect module                                      | Where                                                 | Used for                                                                 |
| -------------------------------------------------- | ----------------------------------------------------- | ------------------------------------------------------------------------ |
| `Schema`                                           | `packages/domain`                                     | Branded types, typed errors, and validation shared by every app          |
| `HttpApi` (`effect/http-api`)                      | `packages/contracts/src/api`, `apps/api`              | The REST contract, its handlers, the OpenAPI document, and typed clients |
| `Rpc` (`effect/rpc`)                               | `packages/contracts/src/rpc`, `apps/react-app/worker` | Typed procedures between the React app and its Worker                    |
| `Atom` (`effect/reactivity`, `@effect/atom-react`) | `apps/react-app/src/atoms`                            | React queries and mutations with cache invalidation                      |
| `Command` (`effect/cli`)                           | `apps/cli`                                            | A CLI that calls the API through the HTTP contract                       |
| `McpServer` (`effect/ai`)                          | `apps/mcp`                                            | MCP tools that call the API through the HTTP contract                    |
| `LanguageModel` (`effect/ai`)                      | `packages/ai`                                         | Schema-validated AI operations with prompt evals                         |
| `SqlClient` (`effect/sql`, `@effect/sql-pg`)       | `packages/db`                                         | Query programs over PostgreSQL                                           |

## Quick start

Needs [mise](https://mise.jdx.dev): it pins Bun, the Node.js the
[Cloudflare CLI](https://developers.cloudflare.com/cf/) (`cf`) runs on, and the commit gate's tools
(`.config/mise/conf.d/`). The tests need Docker.

```bash
make deps        # Pinned tools, then bun install
make hooks       # Git hooks (lefthook), once per clone
make check       # Format, lint, type check
make test        # Run all tests (Docker running)
bun run build    # Build packages and apps
```

Then start everything, Docker running (see [Local development](#local-development)):

```bash
bun run dev                      # Postgres + migrations, then all three Workers:
                                 #   api        http://127.0.0.1:8787
                                 #   react-app  http://localhost:3001
                                 #   mcp        http://127.0.0.1:8788/mcp
bun apps/cli/src/index.ts --help # CLI
```

## Architecture

Four apps — the `api` REST Worker, `react-app` (SPA plus RPC Worker), the `mcp` Worker and a Bun
`cli` — over shared packages: `domain`, `contracts`, `db`, `cloudflare`, `ai`, `ui`. What each owns,
which way dependencies point and where new code goes: [docs/DESIGN.md](docs/DESIGN.md).

## Applications

### `api`

REST API built with `effect/http-api` and served by `@repo/cloudflare`.

- `GET /api/health`: health check
- `GET /api/users`: list users
- `GET /api/users/:id`: get a user by ID
- `POST /api/users`: create a user
- `GET /api/openapi.json`: OpenAPI document
- `GET /api/docs`: interactive Scalar API reference

`src/index.ts` is the whole entry point: it picks the live database layer and hands it to
`makeWorker` in `src/runtime.ts`.

### `react-app`

A React SPA (Vite, TanStack Router, Tailwind) and an Effect RPC Worker on one origin. The Worker
serves the shared `UsersRpc` group at `/rpc`. Every other path is a static asset with SPA fallback.
React calls the procedures through the typed client and atoms in `src/atoms/`.

Reusable controls and design tokens come from `@repo/ui` (`@repo/ui/button`, `@repo/ui/text-field`).
The app loads the UI SDK stylesheet and the shared theme in `src/styles.css`.

### `mcp`

A standalone MCP Worker (Streamable HTTP at `/mcp`) with schema-validated tools that call the API:
`health`, plus `get_user` in local development. See the [MCP guide](apps/mcp/README.md) for setup,
deployment, and tests.

### `cli`

A Bun CLI for API health and user management. Arguments are validated with the domain schemas, and
requests go through the shared HTTP contract.

```bash
export API_URL=http://localhost:8787
bun apps/cli/src/index.ts users list --json
bun apps/cli/src/index.ts users create --email ada@example.com --name Ada
```

See the [CLI guide](apps/cli/README.md) for commands, exit codes, and tests.

## Packages

All packages use the `@repo/*` namespace.

### `@repo/domain`

Core schemas and errors (Effect Schema). Errors carry their HTTP status, so the API maps them
automatically:

```typescript
export class UserNotFoundError extends S.TaggedError<UserNotFoundError>()(
  "UserNotFoundError",
  { id: S.Number, message: S.String },
  { httpApiStatus: 404 },
) {}
```

### `@repo/contracts`

The contract between clients and servers.

- `@repo/contracts/api`: `WorkerApi` with `HealthGroup` and `UsersGroup` (served under `/api`), and
  `ApiOriginSchema` for client configuration
- `@repo/contracts/rpc`: `UsersRpc` (`getUser`, `listUsers`, `createUser`)

### `@repo/db`

Drizzle tables and migrations, the `Database` service, the scoped `connect` factory, and reusable
query programs written with the Effect SQL template tag and decoded with Effect Schema.

```typescript
import { UserQueries } from "@repo/db/queries";

// The caller provides the Database service.
const findUser = (id: number) =>
  Effect.gen(function* () {
    return yield* UserQueries.findUserById(id);
  });
```

See the [DB package guide](packages/db/README.md) for adding queries, changing the schema, and
testing against Postgres.

### `@repo/cloudflare`

The Effect Worker adapter and typed binding wrappers. `Worker.make` owns the isolate and request
scopes. `makeCloudflare` gives cast-free accessors over the `Env` that `cf workers types` generates
from each app's `cloudflare.config.ts`:

```typescript
const { hyperdrive, r2, kv, queue } = makeCloudflare<Env>(() => env);

// In a handler:
Effect.gen(function* () {
  const { connectionString } = yield* hyperdrive((e) => e.HYPERDRIVE);
});
```

### `@repo/ai`

Schema-validated AI operations built on `LanguageModel.generateObject`, with versioned prompt layers
and a prompt eval runner. The example drafts an email and runs without credentials. See the
[AI package guide](packages/ai/README.md).

### `@repo/ui`

React controls, component CSS, and design tokens built on UI SDK.

## Local development

`bun run dev` starts `packages/db`'s docker-compose Postgres, applies the migrations, then runs
every Worker's `cf dev`. One app at a time: `bun run dev:api`, `dev:react-app` (each with the
database) or `dev:mcp` (it reaches the database only through the API). `bun run dev:db` alone starts
and migrates the database; `bun run dev:reset` stops it and deletes its data.

`cf dev` connects the api and react-app Hyperdrive bindings to this database. Another database:
[docs/CLOUDFLARE.md](docs/CLOUDFLARE.md#local-development).

Deploy an app from the repo root with `bun run --filter <app> deploy` (api, react-app, or mcp),
which runs `cf deploy`. Set your Hyperdrive ID in each `cloudflare.config.ts` first, and `API_URL`
for mcp. Sign in once with `cf auth login`, or set `CLOUDFLARE_API_TOKEN` and
`CLOUDFLARE_ACCOUNT_ID` in CI.

## Cloudflare CLI

Each Worker app (api, react-app, mcp) declares its settings and bindings in a typed
`cloudflare.config.ts`. The app scripts call `cf`, which each Worker app pins from the root catalog:

| Script       | Runs               | Does                                                   |
| ------------ | ------------------ | ------------------------------------------------------ |
| `dev`        | `cf dev`           | Local dev server                                       |
| `build`      | `cf build`         | Writes Build Output to `.cloudflare/output/v1/`        |
| `deploy`     | `cf deploy`        | Builds, uploads, and deploys                           |
| `cf-typegen` | `cf workers types` | Writes `Env` and runtime types to `.cloudflare/types/` |

What `cf` does not confess on its own — Node not Bun, generated `Env`, two bundlers, remote by
default: [docs/CLOUDFLARE.md](docs/CLOUDFLARE.md).

## Project structure

```
effect-worker-mono/
├── apps/
│   ├── api/                  # REST API Worker
│   │   ├── cloudflare.config.ts  # Worker config and bindings (cf)
│   │   └── src/
│   │       ├── index.ts      # Entry point: selects the live layers
│   │       ├── runtime.ts    # Router and API groups
│   │       ├── handlers/     # Handler implementations
│   │       └── services/     # Request-time service layers
│   ├── react-app/
│   │   ├── src/              # SPA: routes and atoms calling /rpc
│   │   └── worker/           # Effect RPC server (UsersRpc) at /rpc
│   ├── mcp/                  # MCP Worker: tools and generated API client
│   └── cli/                  # Bun CLI: commands and generated API client
├── packages/
│   ├── domain/               # Schemas and errors
│   ├── contracts/            # api/ (HttpApi) and rpc/ (RpcGroup)
│   ├── db/                   # Drizzle schema, migrations, connect, queries
│   ├── cloudflare/           # Worker adapter and binding wrappers
│   ├── ai/                   # AI operations, examples, and evals
│   └── ui/                   # React controls and design tokens
├── docs/                     # Design and Cloudflare notes
├── .agents/skills/           # Agent skills: effect-atom, effect-v4, ui-sdk
└── .claude/skills            # Symlink to .agents/skills
```

## Scripts

| Command             | Description                                                      |
| ------------------- | ---------------------------------------------------------------- |
| `bun run dev`       | Postgres + migrations, then every Worker's dev server            |
| `bun run dev:<app>` | One app: `api`, `react-app` (with Postgres) or `mcp`             |
| `bun run dev:reset` | Stop the local Postgres and delete its data                      |
| `bun run build`     | Build packages and apps                                          |
| `bun run check`     | Format check, lint, type check (`make check` adds workflow lint) |
| `bun run fix`       | Format with oxfmt                                                |
| `bun run typecheck` | Type check every package and app                                 |
| `bun test`          | Run all tests (Docker running)                                   |
| `bun run test:db`   | Run the PostgreSQL suite                                         |
| `bun run coverage`  | Generate a coverage report                                       |
| `bun run clean`     | Remove package `dist` folders                                    |

GitHub Actions runs `make check`, the migration check, the tests and the build on every pull request
and push to `main`.

## Working with agents

[AGENTS.md](AGENTS.md) (`CLAUDE.md` links to it) is how an agent works here: what it runs and what
is the maintainer's, where knowledge goes, the commit gate. What the code is lives in
[docs/DESIGN.md](docs/DESIGN.md) and [docs/CLOUDFLARE.md](docs/CLOUDFLARE.md); the GitHub settings
the workflows assume, in [docs/REPOSITORY.md](docs/REPOSITORY.md). Skills sit in `.agents/skills/`
(effect-v4, effect-atom, ui-sdk); `.claude/skills` links there.

## Tech stack

| Category       | Technology                                                                                                    |
| -------------- | ------------------------------------------------------------------------------------------------------------- |
| Runtime        | Cloudflare Workers (Bun for the CLI)                                                                          |
| Framework      | Effect v4 (`effect@4.2.1`)                                                                                    |
| HTTP           | `effect/http`, `effect/http-api`                                                                              |
| RPC            | `effect/rpc`                                                                                                  |
| CLI            | `effect/cli`, `@effect/platform-bun`                                                                          |
| MCP and AI     | `effect/ai`, `@effect/ai-openai` (evals)                                                                      |
| UI             | React 19, Vite, TanStack Router, Tailwind, UI SDK, `@effect/atom-react`                                       |
| Database       | PostgreSQL via `@effect/sql-pg` and Hyperdrive; Drizzle ORM `0.45.4` schema, Drizzle Kit `0.31.11` migrations |
| Build and test | Bun workspaces, TypeScript, Bun test                                                                          |
| Deployment     | Cloudflare CLI (`cf`)                                                                                         |

## License

See [LICENSE](./LICENSE) for details.
