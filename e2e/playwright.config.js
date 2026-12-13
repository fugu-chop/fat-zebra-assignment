// @ts-check
const { defineConfig } = require("@playwright/test");

const PORT = 3001; // the `e2e` compose service; dev stays on 3000

module.exports = defineConfig({
  testDir: "./tests",
  // One worker: tests share one seeded database and the login rate limit.
  workers: 1,
  fullyParallel: false,
  forbidOnly: !!process.env.CI,
  retries: process.env.CI ? 1 : 0,
  reporter: [["list"], ["html", { open: "never" }]],

  use: {
    baseURL: `http://localhost:${PORT}`,
    // Installed Google Chrome by default (no browser download). Set
    // PLAYWRIGHT_CHANNEL=chromium to use Playwright's bundled build instead.
    channel: process.env.PLAYWRIGHT_CHANNEL === "chromium" ? undefined : "chrome",
    trace: "retain-on-failure",
    screenshot: "only-on-failure",
  },

  projects: [
    // Logs in once per role and saves the cookies (see tests/auth.setup.js).
    { name: "setup", testMatch: /auth\.setup\.js/ },
    { name: "chrome", dependencies: ["setup"], testIgnore: /auth\.setup\.js/ },
  ],

  // Fresh server + reset, seeded database for every run.
  webServer: {
    // rm first: clears a container left behind by an interrupted run.
    command: "docker compose --profile e2e rm -sf e2e && docker compose --profile e2e up e2e",
    cwd: "..",
    url: `http://localhost:${PORT}/up`,
    reuseExistingServer: false,
    timeout: 180_000,
    stdout: "ignore",
    stderr: "pipe",
    // SIGTERM lets `docker compose up` stop the container; the default kill leaves it running.
    gracefulShutdown: { signal: "SIGTERM", timeout: 15_000 },
  },
});
