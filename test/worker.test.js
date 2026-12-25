import { describe, it } from "node:test";
import assert from "node:assert/strict";
import worker from "../src/index.js";
import { APPS } from "../src/catalog.js";

async function fetchPath(path, init) {
  return worker.fetch(new Request(`https://roku-ready.ourhootshouse.workers.dev${path}`, init), {}, { waitUntil() {} });
}

function assertSecurityHeaders(response) {
  assert.equal(response.headers.get("X-Content-Type-Options"), "nosniff");
  assert.equal(response.headers.get("Referrer-Policy"), "no-referrer");
  assert.equal(response.headers.get("X-Frame-Options"), "DENY");
  const csp = response.headers.get("Content-Security-Policy") || "";
  assert.match(csp, /default-src 'none'/);
  assert.match(csp, /frame-ancestors 'none'/);
  assert.match(csp, /script-src 'self'/);
}

describe("worker routing", () => {
  it("serves the app shell on /", async () => {
    const response = await fetchPath("/");
    assert.equal(response.status, 200);
    assert.match(response.headers.get("Content-Type"), /text\/html/);
    const html = await response.text();
    assert.match(html, /Roku Ready/);
    assert.match(html, /never asks for, sees, or stores streaming passwords/);
    assert.match(html, /official TV activation page/);
    assert.doesNotMatch(html, /type=["']password["']/i);
    assertSecurityHeaders(response);
  });

  it("serves CSS, JS, catalog, health, and favicon", async () => {
    const css = await fetchPath("/app.css");
    const js = await fetchPath("/app.js");
    const qr = await fetchPath("/qr.js");
    const catalog = await fetchPath("/api/catalog");
    const health = await fetchPath("/health");
    const favicon = await fetchPath("/favicon.svg");
    assert.equal(css.status, 200);
    assert.equal(js.status, 200);
    assert.equal(qr.status, 200);
    assert.equal(catalog.status, 200);
    assert.equal(health.status, 200);
    assert.equal(favicon.status, 200);
    assert.match(await css.text(), /--accent: #8b5cf6/);
    const client = await js.text();
    assert.match(client, /Open Activation Page/);
    assert.match(client, /localStorage/);
    assert.doesNotMatch(client, /\sstyle="/);
    assert.match(await qr.text(), /function qrSvg/);
    const payload = await catalog.json();
    assert.equal(payload.apps.length, APPS.length);
    assert.deepEqual(await health.json(), { ok: true, app: "roku-ready" });
    for (const response of [css, js, qr, catalog, health, favicon]) assertSecurityHeaders(response);
  });

  it("returns 404 for unknown paths and 405 for POST", async () => {
    const missing = await fetchPath("/nope");
    const posted = await fetchPath("/", { method: "POST" });
    assert.equal(missing.status, 404);
    assert.equal(posted.status, 405);
    assertSecurityHeaders(missing);
    assertSecurityHeaders(posted);
  });

  it("supports HEAD on the homepage", async () => {
    const response = await fetchPath("/", { method: "HEAD" });
    assert.equal(response.status, 200);
    assert.equal(await response.text(), "");
    assertSecurityHeaders(response);
  });
});
