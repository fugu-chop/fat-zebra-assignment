// Viewer: read-only UI. (The API enforces this too; see the request specs.)
const { test, expect, ACCOUNTS } = require("./support");

test.use({ storageState: ACCOUNTS.viewer.stateFile });

test("sees the user list but no create form or edit controls", async ({ page }) => {
  await page.goto("/");

  await expect(page.locator("#whoami-text")).toHaveText("viewer@example.com (viewer)");
  await expect(page.locator("#users-body tr").first()).toBeVisible();
  await expect(page.getByRole("heading", { name: "Add user" })).toBeHidden();
  await expect(page.getByRole("button", { name: "Edit" })).toHaveCount(0);
});
