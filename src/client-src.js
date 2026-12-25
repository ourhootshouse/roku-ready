export const CLIENT_JS = `const STORAGE_KEY = "roku-ready-v1";
const $ = (sel, root = document) => root.querySelector(sel);

const ui = {
  view: "home",
  tvId: null,
  setup: null,
  notice: "",
};

function uid() {
  return crypto.randomUUID ? crypto.randomUUID() : \`id-\${Date.now()}-\${Math.random().toString(16).slice(2)}\`;
}

function esc(value) {
  return String(value ?? "").replace(/[&<>"']/g, (ch) => ({
    "&": "&amp;",
    "<": "&lt;",
    ">": "&gt;",
    '"': "&quot;",
    "'": "&#39;",
  }[ch]));
}

function loadState() {
  try {
    const raw = JSON.parse(localStorage.getItem(STORAGE_KEY) || "null");
    if (raw && typeof raw === "object") {
      return {
        tvs: Array.isArray(raw.tvs) ? raw.tvs : [],
        customPresets: Array.isArray(raw.customPresets) ? raw.customPresets : [],
        customApps: Array.isArray(raw.customApps) ? raw.customApps : [],
        guestCard: raw.guestCard || { name: "", checkout: "", apps: [] },
      };
    }
  } catch {}
  return { tvs: [], customPresets: [], customApps: [], guestCard: { name: "", checkout: "", apps: [] } };
}

function saveState() {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
}

function defaultGuestApps() {
  const preset = (window.ROKU?.presets || []).find((p) => p.id === "guest");
  return preset ? [...preset.appIds] : ["netflix", "disneyplus", "hulu", "prime", "max", "youtube", "appletv"];
}

let state = loadState();

function allApps() {
  return [...window.ROKU.apps, ...state.customApps];
}

function appById(id) {
  return allApps().find((app) => app.id === id);
}

function allPresets() {
  return [...window.ROKU.presets, ...state.customPresets];
}

function presetById(id) {
  return allPresets().find((preset) => preset.id === id);
}

function guestFromLocation() {
  const params = new URLSearchParams(location.search);
  if (params.get("guest") !== "1" && !location.hash.includes("guest=1")) return null;
  const source = params.get("guest") === "1" ? params : new URLSearchParams(location.hash.replace(/^#/, ""));
  const apps = String(source.get("a") || "").split(/[.,]/).map((id) => id.trim()).filter(Boolean);
  const name = (source.get("n") || "").trim();
  if (!name && !apps.length) return null;
  return { name: name || "Welcome", checkout: (source.get("c") || "").trim(), apps };
}

function encodeGuestUrl(card) {
  const params = new URLSearchParams();
  params.set("guest", "1");
  if (card.name) params.set("n", card.name);
  if (card.checkout) params.set("c", card.checkout);
  if (card.apps?.length) params.set("a", card.apps.join("."));
  return \`\${location.origin}/?\${params.toString()}\`;
}

function parseHash() {
  const hash = location.hash.replace(/^#/, "") || "/";
  const parts = hash.split("/").filter(Boolean);
  if (guestFromLocation()) {
    ui.view = "guest";
    return;
  }
  if (parts[0] === "setup") {
    ui.view = "setup";
    if (!ui.setup) {
      const preset = presetById("main");
      ui.setup = { step: 1, name: "", presetId: preset.id, appIds: [...preset.appIds] };
    }
  }
  else if (parts[0] === "tv" && parts[1]) {
    ui.view = "tv";
    ui.tvId = parts[1];
  } else if (parts[0] === "presets") ui.view = "presets";
  else if (parts[0] === "host") ui.view = "host";
  else ui.view = "home";
}

function go(path) {
  location.hash = path;
}

function tvProgress(tv) {
  const total = tv.apps.length || 1;
  const done = tv.apps.filter((item) => item.status === "done" || item.status === "skipped").length;
  return Math.round((done / total) * 100);
}

function startSetup(presetId = "main") {
  const preset = presetById(presetId) || presetById("main");
  ui.setup = {
    step: 1,
    name: "",
    presetId: preset.id,
    appIds: [...preset.appIds],
  };
  go("/setup");
}

function createTvFromSetup() {
  const setup = ui.setup;
  const name = setup.name.trim() || "Living Room Roku";
  const tv = {
    id: uid(),
    name,
    presetId: setup.presetId,
    createdAt: Date.now(),
    wizardStep: 3,
    apps: setup.appIds.map((id) => ({ id, status: "pending" })),
  };
  state.tvs.unshift(tv);
  saveState();
  ui.setup = null;
  go(\`/tv/\${tv.id}\`);
}

function currentTv() {
  return state.tvs.find((tv) => tv.id === ui.tvId);
}

function setAppStatus(tv, appId, status) {
  const item = tv.apps.find((app) => app.id === appId);
  if (item) item.status = status;
  saveState();
  render();
}

function logo() {
  return \`<span class="logo" aria-hidden="true"><svg viewBox="0 0 24 24" fill="none"><rect x="3" y="5" width="18" height="12" rx="2.5" stroke="white" stroke-width="1.8"/><path d="M8 20h8" stroke="white" stroke-width="1.8" stroke-linecap="round"/><path d="M10 9.2v3.6L14.2 11 10 9.2Z" fill="white"/></svg></span>\`;
}

function privacyNote() {
  return \`<aside class="privacy"><strong>Passwords stay on your phone.</strong> Roku Ready never asks for, sees, or stores streaming passwords or cookies. Each sign-in opens the service’s official TV activation page so Apple Passwords, Face ID, or Google Password Manager can autofill safely.</aside>\`;
}

function topbar(title, subtitle) {
  return \`<header class="topbar"><a class="brand" href="#/">\${logo()}<div><strong>Roku Ready</strong><span>\${esc(subtitle || "Phone-guided TV setup")}</span></div></a>\${title ? \`<span class="kicker">\${esc(title)}</span>\` : ""}</header>\`;
}

function nav() {
  if (ui.view === "guest") return "";
  const item = (id, label, path) => \`<button class="\${ui.view === id ? "on" : ""}" data-go="\${path}">\${label}</button>\`;
  return \`<nav class="nav no-print"><div class="nav-inner">\${item("home", "Home", "/")}\${item("setup", "Set up", "/setup")}\${item("presets", "Presets", "/presets")}\${item("host", "Guests", "/host")}</div></nav>\`;
}

function appBadge(app) {
  return \`<span class="badge" data-color="\${esc(app.color || "#6d28d9")}">\${esc(app.short || app.name.slice(0, 2))}</span>\`;
}

function renderHome() {
  const tvs = state.tvs.map((tv) => {
    const pending = tv.apps.filter((app) => app.status !== "done").length;
    return \`<article class="tv-card"><div class="app-head"><div><h3>\${esc(tv.name)}</h3><p class="muted">\${pending ? \`\${pending} apps still need a sign-in\` : "All set — tap to re-sign in anytime"}</p></div><span class="status \${pending ? "" : "done"}">\${tvProgress(tv)}%</span></div><div class="progress"><span data-progress="\${tvProgress(tv)}"></span></div><button class="btn secondary" data-open-tv="\${esc(tv.id)}">Open \${esc(tv.name)}</button></article>\`;
  }).join("");
  return \`\${topbar("", "Families & Airbnb hosts")}
    <section class="hero">
      <p class="kicker">2-minute setup</p>
      <h1>Get every Roku TV signed in from your phone.</h1>
      <p>Name the TV, pick a household preset, then tap through official activation pages. No passwords are typed into this app.</p>
      <button class="btn primary" data-start="main">Start a new TV setup</button>
    </section>
    \${privacyNote()}
    <section class="section">
      <h2>Household presets</h2>
      <div class="grid-2">\${allPresets().map((preset) => \`<button class="preset" data-start="\${esc(preset.id)}"><p class="kicker">\${esc(preset.name)}</p><h3>\${preset.appIds.length} apps</h3><p class="muted">\${esc(preset.blurb || "Custom household preset")}</p></button>\`).join("")}</div>
    </section>
    <section class="section">
      <h2>My TVs</h2>
      <div class="stack">\${tvs || \`<div class="card empty">No TVs yet. Start a setup and this phone will remember progress.</div>\`}</div>
    </section>
    <section class="section">
      <article class="card">
        <p class="kicker">Airbnb & guests</p>
        <h3>Share a welcome card with a QR code</h3>
        <p class="muted">Guests get a 3-step Roku Guest Mode guide and 1-tap activation links. Their logins wipe at checkout.</p>
        <button class="btn secondary" data-go="/host">Create guest welcome</button>
      </article>
    </section>\`;
}

function renderSetup() {
  const setup = ui.setup;
  const preset = presetById(setup.presetId);
  const steps = \`<div class="steps"><b class="\${setup.step === 1 ? "on" : ""}">1 Name</b><b class="\${setup.step === 2 ? "on" : ""}">2 Sync</b><b class="\${setup.step === 3 ? "on" : ""}">3 Sign in</b></div>\`;
  if (setup.step === 1) {
    return \`\${topbar("Setup", "Step 1 of 3")}\${steps}
      <section class="card">
        <h2>Name this Roku TV</h2>
        <p class="muted">Use a room name everyone recognizes, like Bedroom Roku or Basement TV.</p>
        <label>TV name<input id="tv-name" maxlength="40" placeholder="Bedroom Roku" value="\${esc(setup.name)}"></label>
        <div class="section"><h2>Pick a preset</h2>
          <div class="stack">\${allPresets().map((item) => \`<button class="preset \${item.id === setup.presetId ? "active" : ""}" data-pick-preset="\${esc(item.id)}"><h3>\${esc(item.name)}</h3><p class="muted">\${esc(item.blurb || item.appIds.map((id) => appById(id)?.name).filter(Boolean).join(", "))}</p></button>\`).join("")}</div>
        </div>
        <div class="section"><h2>Apps on this TV</h2>
          \${allApps().map((app) => \`<div class="toggle"><div class="app-head">\${appBadge(app)}<strong>\${esc(app.name)}</strong></div><button class="switch \${setup.appIds.includes(app.id) ? "on" : ""}" data-toggle-setup="\${esc(app.id)}" aria-pressed="\${setup.appIds.includes(app.id)}"><i></i><span class="sr">Toggle \${esc(app.name)}</span></button></div>\`).join("")}
        </div>
        <button class="btn primary" data-setup-next>Continue</button>
      </section>\`;
  }
  if (setup.step === 2) {
    return \`\${topbar("Setup", "Step 2 of 3")}\${steps}
      <section class="card">
        <h2>Quick Roku account sync</h2>
        <p>If this TV signs into the same Roku account as your other TVs, Roku can auto-download the channels you already use.</p>
        <div class="note">Major standalone apps like Disney+, Netflix, and Max still need a quick phone activation after they install. Roku account sync does not replace those app logins.</div>
        \${preset?.guestMode ? \`<div class="note mt">This Guest / Airbnb preset also walks through Roku Guest Mode so visitor logins can wipe at checkout.</div>\` : ""}
        <div class="footer-actions">
          <button class="btn primary" data-setup-next>Start guided sign-in</button>
          <button class="btn ghost" data-setup-back>Back</button>
        </div>
      </section>\`;
  }
  return \`\${topbar("Setup", "Step 3 of 3")}\${steps}<p class="muted">Finish the checklist on the TV page after we save it.</p><button class="btn primary" data-setup-save>Save TV and open checklist</button>\`;
}

function renderTv() {
  const tv = currentTv();
  if (!tv) return \`\${topbar("My TVs")}<div class="card empty">That TV is no longer on this phone. <button class="btn secondary" data-go="/">Back home</button></div>\`;
  const remaining = tv.apps.filter((item) => item.status === "pending").length;
  const cards = tv.apps.map((item, index) => {
    const app = appById(item.id);
    if (!app) return "";
    return \`<article class="app-card">
      <div class="app-head">\${appBadge(app)}<div><p class="kicker">App \${index + 1} of \${tv.apps.length}</p><h3>\${esc(app.name)}</h3></div><span class="status \${esc(item.status)}">\${esc(item.status)}</span></div>
      <p class="hint">\${esc(app.hint)}</p>
      <a class="btn primary" href="\${esc(app.url)}" target="_blank" rel="noopener noreferrer">Open Activation Page</a>
      <div class="row mt">
        <button class="btn ok small" data-status="\${esc(app.id)}" data-value="done">Done</button>
        <button class="btn secondary small" data-status="\${esc(app.id)}" data-value="skipped">Skip</button>
        <button class="btn ghost small" data-resign="\${esc(app.id)}">Re-sign in</button>
      </div>
    </article>\`;
  }).join("");
  return \`\${topbar(tv.name, "Guided Sign-In Relay")}
    <section class="hero">
      <p class="kicker">\${esc(presetById(tv.presetId)?.name || "Custom")}</p>
      <h1>\${esc(tv.name)}</h1>
      <p>\${remaining ? \`\${remaining} apps still waiting. Open the TV app first, then tap the activation page.\` : "This TV is ready. Use Re-sign in if an app logs itself out later."}</p>
      <div class="progress"><span data-progress="\${tvProgress(tv)}"></span></div>
    </section>
    \${privacyNote()}
    <div class="stack">\${cards}</div>
    <div class="footer-actions">
      <button class="btn secondary" data-go="/">Finish Later</button>
      <button class="btn danger" data-delete-tv="\${esc(tv.id)}">Remove this TV</button>
    </div>\`;
}

function renderPresets() {
  return \`\${topbar("Presets", "Customize the household")}
    <section class="hero"><h1>Presets you can reuse</h1><p>Toggle apps, save a custom preset, or add a streaming app with its official activation URL.</p></section>
    <div class="stack">\${allPresets().map((preset) => \`<article class="preset"><p class="kicker">\${preset.custom ? "Custom preset" : "Household preset"}</p><h3>\${esc(preset.name)}</h3><p class="muted">\${esc(preset.appIds.map((id) => appById(id)?.name).filter(Boolean).join(" · "))}</p><button class="btn secondary" data-start="\${esc(preset.id)}">Use for a new TV</button>\${preset.custom ? \`<button class="btn ghost mt" data-delete-preset="\${esc(preset.id)}">Delete preset</button>\` : ""}</article>\`).join("")}</div>
    <section class="card section">
      <h2>Create a custom preset</h2>
      <label>Preset name<input id="preset-name" maxlength="32" placeholder="Lake house TV"></label>
      <div class="section">\${allApps().map((app) => \`<div class="toggle"><div class="app-head">\${appBadge(app)}<strong>\${esc(app.name)}</strong></div><button class="switch" data-toggle-new="\${esc(app.id)}"><i></i></button></div>\`).join("")}</div>
      <button class="btn primary" id="save-preset">Save custom preset</button>
    </section>
    <section class="card section">
      <h2>Add a custom streaming app</h2>
      <p class="muted">Only official https activation pages. Roku Ready still never asks for the password.</p>
      <div class="stack">
        <label>App name<input id="custom-name" maxlength="32" placeholder="Crunchyroll"></label>
        <label>Official activation URL<input id="custom-url" maxlength="180" placeholder="https://www.crunchyroll.com/activate"></label>
        <label>TV hint<input id="custom-hint" maxlength="90" placeholder="TV shows a code. Enter it on the activation page."></label>
        <button class="btn secondary" id="save-app">Add app</button>
      </div>
    </section>\`;
}

function renderHost() {
  const card = state.guestCard;
  const url = encodeGuestUrl(card);
  let qr = "";
  try { qr = qrSvg(url); } catch { qr = "<p>QR code is too long. Shorten the property name or app list.</p>"; }
  return \`\${topbar("Guests", "Shareable welcome")}
    <section class="hero"><h1>Guest welcome card</h1><p>Print or screenshot the QR code. The link is stateless: everything the guest needs is in the URL.</p></section>
    <section class="card">
      <div class="stack">
        <label>Property or room name<input id="guest-name" maxlength="48" value="\${esc(card.name)}" placeholder="The Hoot House"></label>
        <label>Optional checkout reminder<input id="guest-checkout" maxlength="80" value="\${esc(card.checkout)}" placeholder="Checkout Sunday at 11am"></label>
      </div>
      <div class="section"><h2>Apps guests can activate</h2>
        \${allApps().map((app) => \`<div class="toggle"><div class="app-head">\${appBadge(app)}<strong>\${esc(app.name)}</strong></div><button class="switch \${card.apps.includes(app.id) ? "on" : ""}" data-toggle-guest="\${esc(app.id)}"><i></i></button></div>\`).join("")}
      </div>
      <button class="btn primary" id="save-guest">Update welcome card</button>
    </section>
    <section class="card section" id="print-card">
      <p class="kicker">Printable QR</p>
      <h2>\${esc(card.name || "Guest welcome")}</h2>
      <div class="qr-wrap">\${qr}</div>
      <p class="muted break">\${esc(url)}</p>
      <div class="row no-print">
        <button class="btn secondary" id="copy-guest">Copy guest link</button>
        <button class="btn ghost" id="print-guest">Print card</button>
        <a class="btn primary" href="\${esc(url)}">Preview guest view</a>
      </div>
    </section>\`;
}

function renderGuest() {
  const card = guestFromLocation();
  const apps = (card.apps.length ? card.apps : defaultGuestApps()).map(appById).filter(Boolean);
  return \`\${topbar("Guest", "Welcome")}
    <section class="guest-hero">
      <p class="kicker">You’re checked in</p>
      <h1>\${esc(card.name)}</h1>
      <p class="muted">\${card.checkout ? esc(card.checkout) : "Use your own streaming accounts. Guest Mode signs you out automatically."}</p>
    </section>
    \${privacyNote()}
    <section class="section">
      <h2>3-step Roku Guest Mode</h2>
      <div class="stack">
        <article class="card"><p class="kicker">Step 1</p><h3>Confirm Guest Mode is on</h3><p class="muted">The TV should show a Guest Mode welcome. If it asks for a checkout date, pick the day you leave. Your host can also enable it from Settings → Guest Mode.</p></article>
        <article class="card"><p class="kicker">Step 2</p><h3>Add the apps you use</h3><p class="muted">From the Roku home screen, open Streaming Store and add Netflix, Disney+, or any other app you already pay for.</p></article>
        <article class="card"><p class="kicker">Step 3</p><h3>Sign in from your phone</h3><p class="muted">Open each app on the TV, then tap the matching activation page below. At checkout, Guest Mode wipes those logins automatically.</p></article>
      </div>
    </section>
    <section class="section">
      <h2>1-tap activation</h2>
      <div class="stack">\${apps.map((app) => \`<article class="app-card"><div class="app-head">\${appBadge(app)}<h3>\${esc(app.name)}</h3></div><p class="hint">\${esc(app.hint)}</p><a class="btn primary" href="\${esc(app.url)}" target="_blank" rel="noopener noreferrer">Open Activation Page</a></article>\`).join("")}</div>
    </section>\`;
}

function render() {
  parseHash();
  const root = $("#app");
  const views = { home: renderHome, setup: renderSetup, tv: renderTv, presets: renderPresets, host: renderHost, guest: renderGuest };
  root.innerHTML = (views[ui.view] || renderHome)() + nav();
  document.querySelectorAll("[data-progress]").forEach((el) => {
    el.style.width = \`\${el.dataset.progress}%\`;
  });
  document.querySelectorAll("[data-color]").forEach((el) => {
    el.style.background = el.dataset.color;
  });
  bind();
}

function bind() {
  document.querySelectorAll("[data-go]").forEach((el) => el.addEventListener("click", () => go(el.dataset.go)));
  document.querySelectorAll("[data-start]").forEach((el) => el.addEventListener("click", () => startSetup(el.dataset.start)));
  document.querySelectorAll("[data-open-tv]").forEach((el) => el.addEventListener("click", () => go(\`/tv/\${el.dataset.openTv}\`)));
  document.querySelectorAll("[data-pick-preset]").forEach((el) => el.addEventListener("click", () => {
    const preset = presetById(el.dataset.pickPreset);
    ui.setup.presetId = preset.id;
    ui.setup.appIds = [...preset.appIds];
    render();
  }));
  document.querySelectorAll("[data-toggle-setup]").forEach((el) => el.addEventListener("click", () => {
    const id = el.dataset.toggleSetup;
    ui.setup.appIds = ui.setup.appIds.includes(id) ? ui.setup.appIds.filter((item) => item !== id) : [...ui.setup.appIds, id];
    render();
  }));
  const next = $("[data-setup-next]");
  if (next) next.addEventListener("click", () => {
    if (ui.setup.step === 1) ui.setup.name = $("#tv-name")?.value || "";
    if (ui.setup.step === 1 && !ui.setup.appIds.length) return alert("Pick at least one app for this TV.");
    if (ui.setup.step < 3) ui.setup.step += 1;
    if (ui.setup.step === 3) createTvFromSetup();
    else render();
  });
  const back = $("[data-setup-back]");
  if (back) back.addEventListener("click", () => { ui.setup.step = Math.max(1, ui.setup.step - 1); render(); });
  const save = $("[data-setup-save]");
  if (save) save.addEventListener("click", createTvFromSetup);
  document.querySelectorAll("[data-status]").forEach((el) => el.addEventListener("click", () => setAppStatus(currentTv(), el.dataset.status, el.dataset.value)));
  document.querySelectorAll("[data-resign]").forEach((el) => el.addEventListener("click", () => {
    const app = appById(el.dataset.resign);
    const tv = currentTv();
    const item = tv.apps.find((entry) => entry.id === app.id);
    if (item) item.status = "pending";
    saveState();
    window.open(app.url, "_blank", "noopener,noreferrer");
    render();
  }));
  const del = $("[data-delete-tv]");
  if (del) del.addEventListener("click", () => {
    if (!confirm("Remove this TV from this phone?")) return;
    state.tvs = state.tvs.filter((tv) => tv.id !== del.dataset.deleteTv);
    saveState();
    go("/");
  });
  const newToggles = new Set();
  document.querySelectorAll("[data-toggle-new]").forEach((el) => el.addEventListener("click", () => {
    const id = el.dataset.toggleNew;
    if (newToggles.has(id)) newToggles.delete(id); else newToggles.add(id);
    el.classList.toggle("on");
  }));
  const savePreset = $("#save-preset");
  if (savePreset) savePreset.addEventListener("click", () => {
    const name = $("#preset-name").value.trim();
    if (!name || !newToggles.size) return alert("Name the preset and pick at least one app.");
    state.customPresets.push({ id: \`custom-\${uid()}\`, name, blurb: "Custom household preset", appIds: [...newToggles], custom: true });
    saveState();
    render();
  });
  document.querySelectorAll("[data-delete-preset]").forEach((el) => el.addEventListener("click", () => {
    state.customPresets = state.customPresets.filter((preset) => preset.id !== el.dataset.deletePreset);
    saveState();
    render();
  }));
  const saveApp = $("#save-app");
  if (saveApp) saveApp.addEventListener("click", () => {
    const name = $("#custom-name").value.trim();
    const url = $("#custom-url").value.trim();
    const hint = $("#custom-hint").value.trim() || "Open the app on the TV, then enter the code on this official page.";
    try {
      if (!name || new URL(url).protocol !== "https:") throw new Error("bad");
    } catch {
      return alert("Add an app name and an official https activation URL.");
    }
    state.customApps.push({ id: \`app-\${uid()}\`, name, short: name.slice(0, 2).toUpperCase(), color: "#6d28d9", url, hint });
    saveState();
    render();
  });
  document.querySelectorAll("[data-toggle-guest]").forEach((el) => el.addEventListener("click", () => {
    const id = el.dataset.toggleGuest;
    const apps = state.guestCard.apps.includes(id) ? state.guestCard.apps.filter((item) => item !== id) : [...state.guestCard.apps, id];
    state.guestCard.apps = apps;
    saveState();
    render();
  }));
  const saveGuest = $("#save-guest");
  if (saveGuest) saveGuest.addEventListener("click", () => {
    state.guestCard.name = $("#guest-name").value.trim();
    state.guestCard.checkout = $("#guest-checkout").value.trim();
    saveState();
    render();
  });
  const printGuest = $("#print-guest");
  if (printGuest) printGuest.addEventListener("click", () => window.print());
  const copyGuest = $("#copy-guest");
  if (copyGuest) copyGuest.addEventListener("click", async () => {
    await navigator.clipboard.writeText(encodeGuestUrl(state.guestCard));
    copyGuest.textContent = "Copied";
  });
}

window.addEventListener("hashchange", render);
window.addEventListener("DOMContentLoaded", async () => {
  const boot = await fetch("/api/catalog").then((res) => res.json());
  window.ROKU = boot;
  if (!state.guestCard.apps?.length) state.guestCard.apps = defaultGuestApps();
  render();
});
`;
