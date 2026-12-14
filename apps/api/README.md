# API

The REST API serves the `WorkerApi` contract from `@repo/contracts/api`.

- `src/index.ts` selects the live database layer and exports the Worker.
- `src/runtime.ts` assembles the API groups, validation, and HTTP platform services. `Worker.make`
  builds this graph once per isolate and supplies a fresh scope to each request.
- `src/handlers/users.ts` applies the database layer after the request has decoded. Each users
  request owns its connection and releases it when the handler finishes. Health and OpenAPI use only
  the initialized router.
- `src/services/database.ts` reads the typed Hyperdrive binding and calls the shared `connect`
  factory. A failed acquisition returns the contract's typed 503.

## Local

Bindings and vars live in `cloudflare.config.ts`. Local PostgreSQL and the Hyperdrive override:
[`docs/CLOUDFLARE.md`](../../docs/CLOUDFLARE.md#local-development).
