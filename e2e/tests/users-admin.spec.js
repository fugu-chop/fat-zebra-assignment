// Admin flows: create, inline edit, validation feedback, XSS safety, paging.
const { test, expect, ACCOUNTS, PER_PAGE, uniqueLastName, createUserViaApi, usersTotal } = require("./support");

test.use({ storageState: ACCOUNTS.admin.stateFile });

const createForm = (page) => page.locator("#create-form");
const rowFor = (page, text) => page.locator("#users-body tr", { hasText: text });
// The row being edited is the one containing inputs.
const editingRow = (page) => page.locator("#users-body tr", { has: page.locator("input") });

test.beforeEach(async ({ page }) => {
  await page.goto("/");
  await expect(page.locator("#whoami-text")).toHaveText("admin@example.com (admin)");
});

test("shows the add-user form and edit buttons", async ({ page }) => {
  await expect(page.getByRole("heading", { name: "Add user" })).toBeVisible();
  await expect(page.getByRole("button", { name: "Edit" }).first()).toBeVisible();
});

test("creates a user and resets the form", async ({ page }) => {
  const lastName = uniqueLastName("Create");

  await createForm(page).getByLabel("First name").fill("Grace");
  await createForm(page).getByLabel("Last name").fill(lastName);
  await createForm(page).getByLabel("Date of birth").fill("1906-12-09");
  await createForm(page).getByRole("button", { name: "Add" }).click();

  await expect(rowFor(page, lastName)).toContainText("1906-12-09");
  await expect(createForm(page).getByLabel("Last name")).toHaveValue("");
});

test("shows field errors from the API next to the inputs", async ({ page }) => {
  await createForm(page).getByLabel("Last name").fill(uniqueLastName("Invalid"));
  await createForm(page).getByLabel("Date of birth").fill("2999-01-01");
  await createForm(page).getByRole("button", { name: "Add" }).click();

  await expect(createForm(page).locator(".field-error")).toHaveText(["can't be blank", "must be in the past"]);
  await expect(createForm(page).getByLabel("First name")).toHaveAttribute("aria-invalid", "true");
});

test("renders HTML-like names as text, never as markup", async ({ page }) => {
  const payload = '<img src=x onerror="window.__xss=1">';
  const lastName = uniqueLastName("Xss");

  await createForm(page).getByLabel("First name").fill(payload);
  await createForm(page).getByLabel("Last name").fill(lastName);
  await createForm(page).getByLabel("Date of birth").fill("1990-01-01");
  await createForm(page).getByRole("button", { name: "Add" }).click();

  await expect(rowFor(page, lastName).locator("td").first()).toHaveText(payload);
  await expect(page.locator("#users-body img")).toHaveCount(0);
  expect(await page.evaluate(() => window.__xss)).toBeUndefined();
});

test("inline edit sends only the changed field", async ({ page }) => {
  const original = uniqueLastName("Edit");
  const renamed = uniqueLastName("Edited");
  await createUserViaApi(page, { first_name: "Ada", last_name: original, date_of_birth: "1815-12-10" });
  await page.reload();

  await rowFor(page, original).getByRole("button", { name: "Edit" }).click();
  await editingRow(page).getByLabel("last name").fill(renamed);
  const patch = page.waitForRequest((request) => request.method() === "PATCH");
  await editingRow(page).getByRole("button", { name: "Save" }).click();

  expect((await patch).postDataJSON()).toEqual({ user: { last_name: renamed } });
  await expect(rowFor(page, renamed)).toContainText("Ada");
});

test("inline edit shows validation errors in the row, and cancel restores it", async ({ page }) => {
  const lastName = uniqueLastName("EditInvalid");
  await createUserViaApi(page, { first_name: "Alan", last_name: lastName, date_of_birth: "1912-06-23" });
  await page.reload();

  await rowFor(page, lastName).getByRole("button", { name: "Edit" }).click();
  await editingRow(page).getByLabel("first name").fill("");
  await editingRow(page).getByRole("button", { name: "Save" }).click();
  await expect(editingRow(page).locator(".field-error")).toHaveText("can't be blank");

  await editingRow(page).getByRole("button", { name: "Cancel" }).click();
  await expect(rowFor(page, lastName)).toContainText("Alan");
});

test("pages through users with Next and Previous", async ({ page }) => {
  // Make sure there is a second page, whatever earlier tests created.
  const missing = PER_PAGE + 1 - (await usersTotal(page));
  for (let i = 0; i < missing; i++) {
    await createUserViaApi(page, { first_name: "Page", last_name: `Zz${uniqueLastName("Page")}`, date_of_birth: "1980-01-01" });
  }
  const total = await usersTotal(page);
  const pages = Math.ceil(total / PER_PAGE);
  await page.reload();

  await expect(page.locator("#page-info")).toHaveText(`Page 1 of ${pages} · ${total} users`);
  await expect(page.getByRole("button", { name: "Previous" })).toBeDisabled();
  await expect(page.locator("#users-body tr")).toHaveCount(PER_PAGE);

  await page.getByRole("button", { name: "Next" }).click();
  await expect(page.locator("#page-info")).toHaveText(`Page 2 of ${pages} · ${total} users`);
  await expect(page.locator("#users-body tr")).toHaveCount(Math.min(PER_PAGE, total - PER_PAGE));

  await page.getByRole("button", { name: "Previous" }).click();
  await expect(page.locator("#page-info")).toHaveText(`Page 1 of ${pages} · ${total} users`);
});
