// Login, session restore and logout. These log in through the form on
// purpose (fresh sessions), because logging out deletes the session row
// and would break the shared ones from auth.setup.js.
const { test, expect, ACCOUNTS, loginViaForm } = require("./support");

test.describe("authentication", () => {
  test("shows the login view with no banner when not logged in", async ({ page }) => {
    await page.goto("/");

    await expect(page.getByRole("heading", { name: "Log in" })).toBeVisible();
    await expect(page.locator("#banner")).toBeHidden();
  });

  test("shows the API's generic message for a wrong password", async ({ page }) => {
    await page.goto("/");

    await loginViaForm(page, { email: ACCOUNTS.admin.email, password: "wrong-password" });

    await expect(page.getByRole("alert")).toHaveText("Invalid email or password");
  });

  test("logs in, survives a reload, logs out, and stays logged out after a reload", async ({ page }) => {
    await page.goto("/");
    await loginViaForm(page, ACCOUNTS.admin);
    await expect(page.locator("#whoami-text")).toHaveText("admin@example.com (admin)");

    await page.reload();
    await expect(page.locator("#whoami-text")).toHaveText("admin@example.com (admin)");

    await page.getByRole("button", { name: "Log out" }).click();
    await expect(page.getByRole("heading", { name: "Log in" })).toBeVisible();
    await page.reload();
    await expect(page.getByRole("heading", { name: "Log in" })).toBeVisible();
  });

  test("a session revoked in another tab is gone after a reload", async ({ page, context }) => {
    await page.goto("/");
    await loginViaForm(page, ACCOUNTS.viewer);
    await expect(page.locator("#users-body tr").first()).toBeVisible();

    // Log out in a second tab: same cookie, so this tab's session row is deleted too.
    const otherTab = await context.newPage();
    await otherTab.goto("/");
    await otherTab.getByRole("button", { name: "Log out" }).click();
    await otherTab.close();

    await page.reload();
    await expect(page.getByRole("heading", { name: "Log in" })).toBeVisible();
  });

  test("shows 'session has ended' when an API call returns 401", async ({ page, context }) => {
    await page.goto("/");
    await loginViaForm(page, ACCOUNTS.admin);
    await expect(page.locator("#users-body tr").first()).toBeVisible();

    await context.clearCookies(); // the next API call is unauthenticated
    await page.getByRole("button", { name: "Edit" }).first().click(); // re-fetches the list

    await expect(page.getByRole("alert")).toHaveText("Your session has ended. Please log in again.");
    await expect(page.getByRole("heading", { name: "Log in" })).toBeVisible();
  });
});
