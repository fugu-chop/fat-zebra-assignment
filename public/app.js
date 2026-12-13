// Minimal SPA for the Users API. No framework, no build step.
//
// Security notes:
// - User data is only ever written with textContent / input.value, never
//   innerHTML, so names like "<img onerror=...>" render as text (no XSS).
// - Auth is the httpOnly session cookie: JS never sees or stores a token.
// - Every write sends Content-Type: application/json, which the API's
//   CsrfGuard requires.

const PER_PAGE = 10;
const FIELDS = ["first_name", "last_name", "date_of_birth"];

const state = { account: null, page: 1, editingId: null };

const $ = (id) => document.getElementById(id);

// ---- API ------------------------------------------------------------------

// Returns { ok, status, body } and does not throw for HTTP errors, so callers
// branch on status instead of wrapping everything in try/catch.
async function api(method, path, payload) {
  const options = { method, credentials: "same-origin", headers: { Accept: "application/json" } };
  if (payload !== undefined) {
    options.headers["Content-Type"] = "application/json";
    options.body = JSON.stringify(payload);
  }

  let response;
  try {
    response = await fetch(`/api/v1${path}`, options);
  } catch (error) {
    console.error(`[${new Date().toISOString()}] api ${method} ${path} network error`, error);
    return { ok: false, status: 0, body: { error: { message: "Network error: is the server running?" } } };
  }

  const body = response.status === 204 ? null : await response.json().catch(() => null);
  if (!response.ok) {
    console.warn(`[${new Date().toISOString()}] api ${method} ${path} -> ${response.status}`, body);
  }
  // Session expired or logged out elsewhere: back to the login screen.
  if (response.status === 401 && path !== "/session") showLogin("Your session has ended. Please log in again.");

  return { ok: response.ok, status: response.status, body };
}

const errorMessage = (result) => result.body?.error?.message ?? `Request failed (${result.status})`;

// ---- Views ----------------------------------------------------------------

function show(viewId) {
  for (const id of ["loading-view", "login-view", "users-view"]) $(id).hidden = id !== viewId;
}

function setBanner(message) {
  $("banner").textContent = message ?? "";
  $("banner").hidden = !message;
}

function showLogin(message) {
  state.account = null;
  state.editingId = null;
  $("whoami").hidden = true;
  setBanner(message);
  show("login-view");
  $("login-form").elements.email_address.focus();
}

const isAdmin = () => state.account?.role === "admin";

function showUsers() {
  $("whoami-text").textContent = `${state.account.email_address} (${state.account.role})`;
  $("whoami").hidden = false;
  // Hiding is UX only; the API enforces permissions (viewers get 403).
  $("create-card").hidden = !isAdmin();
  $("actions-header").hidden = !isAdmin();
  $("create-form").elements.date_of_birth.max = yesterday();
  show("users-view");
  loadUsers();
}

// Date of birth must be in the past; the server checks too.
function yesterday() {
  const d = new Date();
  d.setDate(d.getDate() - 1);
  return d.toISOString().slice(0, 10);
}

// ---- Field errors ----------------------------------------------------------

function clearFieldErrors(container) {
  container.querySelectorAll(".field-error").forEach((el) => el.remove());
  container.querySelectorAll("[aria-invalid]").forEach((el) => el.removeAttribute("aria-invalid"));
}

// details: { field: ["message", ...] } from the API's 422 response.
function showFieldErrors(container, details) {
  clearFieldErrors(container);
  for (const [field, messages] of Object.entries(details ?? {})) {
    const input = container.querySelector(`[name="${field}"]`);
    if (!input) continue;
    input.setAttribute("aria-invalid", "true");
    const note = document.createElement("span");
    note.className = "field-error";
    note.textContent = messages.join(", ");
    input.insertAdjacentElement("afterend", note);
  }
}

// ---- Users table -------------------------------------------------------------

async function loadUsers() {
  const result = await api("GET", `/users?page=${state.page}&per_page=${PER_PAGE}`);
  if (!result.ok) return result.status !== 401 && setBanner(errorMessage(result));

  const { data, meta } = result.body;
  // Deleted rows or a stale page number can leave us past the end.
  if (data.length === 0 && meta.page > 1) {
    state.page = 1;
    return loadUsers();
  }
  renderTable(data);
  renderPager(meta);
}

function cell(text, className) {
  const td = document.createElement("td");
  td.textContent = text;
  if (className) td.className = className;
  return td;
}

function button(label, onClick, variant) {
  const b = document.createElement("button");
  b.type = "button";
  b.textContent = label;
  if (variant) b.className = variant;
  b.addEventListener("click", onClick);
  return b;
}

function renderTable(users) {
  const rows = users.map((user) => (user.id === state.editingId ? editRow(user) : displayRow(user)));
  $("users-body").replaceChildren(...rows);
  $("empty").hidden = users.length > 0;
}

function displayRow(user) {
  const tr = document.createElement("tr");
  tr.append(cell(user.first_name), cell(user.last_name), cell(user.date_of_birth, "date"));
  if (isAdmin()) {
    const actions = cell("", "actions");
    actions.append(button("Edit", () => { state.editingId = user.id; loadUsers(); }, "secondary"));
    tr.append(actions);
  }
  return tr;
}

function editRow(user) {
  const tr = document.createElement("tr");
  for (const field of FIELDS) {
    const input = document.createElement("input");
    input.name = field;
    input.value = user[field];
    input.setAttribute("aria-label", field.replaceAll("_", " "));
    if (field === "date_of_birth") {
      input.type = "date";
      input.max = yesterday();
    } else {
      input.maxLength = 100;
    }
    const td = document.createElement("td");
    td.append(input);
    tr.append(td);
  }
  const actions = cell("", "actions");
  actions.append(
    button("Save", () => saveEdit(user, tr)),
    button("Cancel", () => { state.editingId = null; loadUsers(); }, "secondary"),
  );
  tr.append(actions);
  queueMicrotask(() => tr.querySelector("input").focus());
  return tr;
}

async function saveEdit(user, tr) {
  // PATCH semantics: send only what changed.
  const changes = {};
  for (const field of FIELDS) {
    const value = tr.querySelector(`[name="${field}"]`).value;
    if (value !== user[field]) changes[field] = value;
  }
  if (Object.keys(changes).length === 0) {
    state.editingId = null;
    return loadUsers();
  }

  const result = await api("PATCH", `/users/${user.id}`, { user: changes });
  if (result.ok) {
    state.editingId = null;
    setBanner(null);
    return loadUsers();
  }
  if (result.status === 422) return showFieldErrors(tr, result.body.error.details);
  if (result.status !== 401) setBanner(errorMessage(result));
}

function renderPager({ page, per_page: perPage, total }) {
  const pages = Math.max(1, Math.ceil(total / perPage));
  $("page-info").textContent = `Page ${page} of ${pages} · ${total} user${total === 1 ? "" : "s"}`;
  $("prev").disabled = page <= 1;
  $("next").disabled = page >= pages;
}

// ---- Event wiring --------------------------------------------------------------

// Disable the submit button while a request is in flight (no double submits).
async function withBusy(form, work) {
  const submit = form.querySelector('[type="submit"]');
  submit.disabled = true;
  try {
    await work();
  } finally {
    submit.disabled = false;
  }
}

$("login-form").addEventListener("submit", (event) => {
  event.preventDefault();
  const form = event.currentTarget;
  withBusy(form, async () => {
    const result = await api("POST", "/session", {
      email_address: form.elements.email_address.value,
      password: form.elements.password.value,
    });
    form.elements.password.value = "";
    if (!result.ok) return setBanner(errorMessage(result));

    state.account = result.body.data;
    state.page = 1;
    setBanner(null);
    showUsers();
  });
});

$("logout").addEventListener("click", async () => {
  await api("DELETE", "/session");
  showLogin();
});

$("create-form").addEventListener("submit", (event) => {
  event.preventDefault();
  const form = event.currentTarget;
  withBusy(form, async () => {
    const user = Object.fromEntries(FIELDS.map((field) => [field, form.elements[field].value]));
    const result = await api("POST", "/users", { user });

    if (result.ok) {
      form.reset();
      clearFieldErrors(form);
      setBanner(null);
      return loadUsers();
    }
    if (result.status === 422) return showFieldErrors(form, result.body.error.details);
    if (result.status !== 401) setBanner(errorMessage(result));
  });
});

$("prev").addEventListener("click", () => { state.page -= 1; loadUsers(); });
$("next").addEventListener("click", () => { state.page += 1; loadUsers(); });

// ---- Boot --------------------------------------------------------------------

// Restore an existing session (the cookie survives page reloads).
const session = await api("GET", "/session");
if (session.ok) {
  state.account = session.body.data;
  showUsers();
} else {
  showLogin();
}
