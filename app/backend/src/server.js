import { createApp } from "./app.js";
import { loadConfig } from "./config.js";
import { createDb } from "./db.js";

const RETRY_MS = 2000;
const MAX_TRIES = 30;

async function waitForDatabase(db) {
  for (let attempt = 1; ; attempt += 1) {
    try {
      await db.init();
      return;
    } catch (error) {
      if (attempt === MAX_TRIES) {
        throw error;
      }
      console.log(`Database not ready (${error.message}), try ${attempt} of ${MAX_TRIES}`);
      await new Promise((resolve) => setTimeout(resolve, RETRY_MS));
    }
  }
}

const config = loadConfig();
const db = createDb(config.database);
await waitForDatabase(db);

const server = createApp({ db, ...config }).listen(config.port, () => {
  console.log(`Backend listening on port ${config.port}`);
});

for (const signal of ["SIGTERM", "SIGINT"]) {
  process.on(signal, () => {
    server.close(async () => {
      await db.close();
      process.exit(0);
    });
  });
}
