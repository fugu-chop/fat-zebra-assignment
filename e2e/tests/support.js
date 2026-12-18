// Shared helpers and fixtures for the e2e tests.
const { test: base, expect } = require("@playwright/test");

// Seeded by DatabaseSeeder's development defaults (db/seeds.rb).
const ACCOUNTS = {
  admin: { email: "admin@example.com", password: "admin-pass-123", stateFile: ".auth/admin.json" },
  viewer: { email: "viewer@example.com", password: "viewer-pass-123", stateFile: ".auth/viewer.json" },
};

const PER_PAGE = 10; // matches public/app.js

// Last names starting "Aa" sort first, so a user created by a test is on page 1.
let counter = 0;
const uniqueLastName = (label) => `Aa${label}-${Date.now().toString(36)}${counter++}`;

// Fails any test that logs a CSP violation or an uncaught JS error.
// (Expected noise, like "Failed to load resource: 401", is ignored.)
const test = base.extend({
  page: async ({ page }, use) => {
    const problems = [];
    page.on("console", (msg) => {
      if (/Content Security Policy|Uncaught|TypeError|ReferenceError/.test(msg.text())) problems.push(msg.text());
    });
    page.on("pageerror", (error) => problems.push(`pageerror: ${error.message}`));
    await use(page);
    expect(problems, "console problems").toEqual([]);
  },
});

async function loginViaForm(page, { email, password }) {
  await page.getByLabel("Email").fill(email);
  await page.getByLabel("Password").fill(password);
  await page.getByRole("button", { name: "Log in" }).click();
}

// Creates a user through the API using the page's session cookie.
async function createUserViaApi(page, user) {
  const response = await page.request.post("/api/v1/users", { data: { user } });
  expect(response.status(), await response.text()).toBe(201);
  return (await response.json()).data;
}

async function usersTotal(page) {
  const response = await page.request.get("/api/v1/users?per_page=1");
  return (await response.json()).meta.total;
}

module.exports = { test, expect, ACCOUNTS, PER_PAGE, uniqueLastName, loginViaForm, createUserViaApi, usersTotal };
