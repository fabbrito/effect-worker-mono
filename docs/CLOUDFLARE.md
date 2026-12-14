# Cloudflare

The Workers run, build and deploy with the [Cloudflare CLI](https://developers.cloudflare.com/cf/)
(`cf`), never Wrangler. What the platform does not confess on its own:

- **Config is `cloudflare.config.ts`**, one per Worker app (`defineConfig` and `bindings` from
  `cf/config`): settings, bindings, vars, assets. There is no `wrangler.jsonc`, and Wrangler's
  commands do not read this file.
- **`cf` runs on Node.js, never Bun.** Call it through a package script or `node_modules/.bin/cf`;
  `bun --bun` breaks it. mise pins the Node it runs on.
- **`Env` is generated.** `cf workers types` writes the global `Env` and runtime types to
  `.cloudflare/types/` (ignored by git); `cf dev`, `cf build` and each app's typecheck regenerate
  it. A missing binding type is a stale `.cloudflare/`, not a missing import.
- **Two bundlers.** `api` and `mcp` build with Wrangler's bundler, which `cf` runs from the app's
  own `node_modules`; `react-app` builds with Vite and `@cloudflare/vite-plugin`.
- **Remote by default.** Resource commands act on the account unless given `--local`, and take ids,
  not names. Find one with `cf cli search "<task>"`.
- **Its own login.** `cf` does not reuse Wrangler's; command equivalents:
  [cf for Wrangler users](https://developers.cloudflare.com/cf/wrangler/).

## Local development

`cf dev` points Hyperdrive at `packages/db`'s docker-compose PostgreSQL through
`dev.connectionString` in the app's `cloudflare.config.ts`. Another database is a shell override:

```
CLOUDFLARE_HYPERDRIVE_LOCAL_CONNECTION_STRING_HYPERDRIVE="postgres://postgres:postgres@localhost:5432/effect_worker"
```
