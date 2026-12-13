// Logs in each role through the API once and saves its session cookie, so
// most tests start authenticated. Keeps us well under the login rate limit
// (10 attempts / 3 min per IP).
const { test: setup, expect } = require("@playwright/test");
const { ACCOUNTS } = require("./support");

for (const [role, account] of Object.entries(ACCOUNTS)) {
  setup(`log in as ${role}`, async ({ request }) => {
    const response = await request.post("/api/v1/session", {
      data: { email_address: account.email, password: account.password },
    });
    expect(response.status(), await response.text()).toBe(201);
    await request.storageState({ path: account.stateFile });
  });
}
