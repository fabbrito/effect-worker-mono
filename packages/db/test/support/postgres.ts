import { randomUUID } from "node:crypto";
import { fileURLToPath } from "node:url";

import { PostgreSqlContainer } from "@testcontainers/postgresql";
import { Effect } from "effect";

import { connect } from "../../src/connect.js";
import { Database } from "../../src/database.js";

const packageDir = fileURLToPath(new URL("../../", import.meta.url));
const templateName = "effect_worker_template";

const command = async (cmd: string[], options?: { cwd: string; env: NodeJS.ProcessEnv }) => {
  const child = Bun.spawn(cmd, { ...options, stdout: "pipe", stderr: "pipe" });
  const [stdout, stderr, status] = await Promise.all([
    new Response(child.stdout).text(),
    new Response(child.stderr).text(),
    child.exited,
  ]);
  if (status !== 0) {
    throw new Error(`${cmd.join(" ")} exited with status ${status}\n${stdout}${stderr}`);
  }
  return stdout.trim();
};

export const migrate = (connectionString: string) =>
  command([process.execPath, "run", "db:migrate"], {
    cwd: packageDir,
    env: { ...process.env, DATABASE_URL: connectionString },
  });

const testDatabase = (connectionString: string) => ({
  connectionString,
  run: <A, E>(program: Effect.Effect<A, E, Database>) =>
    Effect.runPromise(
      Effect.scoped(
        Effect.gen(function* () {
          const sql = yield* connect(connectionString);
          return yield* Effect.provideService(program, Database, sql);
        }),
      ),
    ),
});

type TestDatabase = ReturnType<typeof testDatabase>;

// Testcontainers waits for readiness and, through its Ryuk reaper, removes the container even when
// the test process dies before stop().
export const startTestPostgres = async () => {
  const container = await new PostgreSqlContainer("postgres:17-alpine")
    .withDatabase(templateName)
    .withUsername("postgres")
    .withPassword("postgres")
    .withTmpFs({ "/var/lib/postgresql/data": "rw" })
    .start();
  const stop = () => container.stop();

  try {
    const baseUrl = `postgres://postgres:postgres@${container.getHost()}:${container.getPort()}`;
    await migrate(`${baseUrl}/${templateName}`);
    const admin = testDatabase(`${baseUrl}/postgres`);

    // Each test has its own database and sequence state, even when tests overlap.
    const withDatabase = async <A>(
      use: (db: TestDatabase) => Promise<A>,
      { migrated = true } = {},
    ): Promise<A> => {
      const name = `test_${randomUUID().replaceAll("-", "")}`;
      const template = migrated ? templateName : "template0";
      await admin.run(
        Effect.gen(function* () {
          const sql = yield* Database;
          yield* sql`CREATE DATABASE ${sql(name)} TEMPLATE ${sql(template)}`;
        }),
      );
      try {
        return await use(testDatabase(`${baseUrl}/${name}`));
      } finally {
        await admin.run(
          Effect.gen(function* () {
            const sql = yield* Database;
            yield* sql`DROP DATABASE ${sql(name)}`;
          }),
        );
      }
    };

    return { stop, withDatabase };
  } catch (error) {
    await stop().catch(() => undefined);
    throw error;
  }
};
