import { catalogPayload } from "./catalog.js";
import { CSS } from "./styles.js";
import { CLIENT_JS } from "./client-src.js";
import { QR_SOURCE } from "./qr-src.js";

const SECURITY_HEADERS = {
  "Content-Security-Policy":
    "default-src 'none'; script-src 'self'; style-src 'self'; img-src 'self' data:; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'",
  "X-Content-Type-Options": "nosniff",
  "Referrer-Policy": "no-referrer",
  "X-Frame-Options": "DENY",
  "Permissions-Policy": "camera=(), microphone=(), geolocation=()",
  "Cross-Origin-Opener-Policy": "same-origin",
};

const FAVICON = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><rect width="64" height="64" rx="16" fill="#6d28d9"/><rect x="10" y="16" width="44" height="28" rx="6" fill="none" stroke="white" stroke-width="4"/><path d="M22 50h20" stroke="white" stroke-width="4" stroke-linecap="round"/><path d="M28 24v12l12-6-12-6z" fill="white"/></svg>`;

function withHeaders(response, extra = {}) {
  const headers = new Headers(response.headers);
  for (const [key, value] of Object.entries({ ...SECURITY_HEADERS, ...extra })) {
    headers.set(key, value);
  }
  return new Response(response.body, { status: response.status, statusText: response.statusText, headers });
}

function htmlPage() {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
  <meta name="theme-color" content="#6d28d9">
  <meta name="description" content="Phone-guided Roku TV setup for families and Airbnb hosts. Official activation links only — Roku Ready never sees your passwords.">
  <title>Roku Ready · Phone-guided TV setup</title>
  <link rel="icon" href="/favicon.svg" type="image/svg+xml">
  <link rel="stylesheet" href="/app.css">
</head>
<body>
  <a class="skip" href="#app">Skip to content</a>
  <main id="app" class="app">
    <section class="hero">
      <p class="kicker">Roku Ready</p>
      <h1>Phone-guided Roku TV setup</h1>
      <p>Loading your household presets…</p>
    </section>
    <aside class="privacy"><strong>Passwords stay on your phone.</strong> Roku Ready never asks for, sees, or stores streaming passwords or cookies. Sign-ins open each service’s official TV activation page so your phone password manager can autofill safely.</aside>
  </main>
  <noscript>
    <main class="app">
      <section class="hero">
        <h1>Roku Ready needs JavaScript</h1>
        <p>This companion stores TV progress on your phone and never collects streaming passwords. Enable JavaScript to start the guided setup.</p>
      </section>
    </main>
  </noscript>
  <script src="/qr.js"></script>
  <script src="/app.js"></script>
</body>
</html>`;
}

function text(body, type, cache = "no-store") {
  return withHeaders(
    new Response(body, {
      headers: {
        "Content-Type": type,
        "Cache-Control": cache,
      },
    }),
  );
}

function json(data, status = 200) {
  return withHeaders(
    new Response(JSON.stringify(data), {
      status,
      headers: {
        "Content-Type": "application/json; charset=utf-8",
        "Cache-Control": "no-store",
      },
    }),
  );
}

function notFound() {
  return withHeaders(new Response("Not found", { status: 404, headers: { "Content-Type": "text/plain; charset=utf-8" } }));
}

function methodNotAllowed() {
  return withHeaders(new Response("Method not allowed", { status: 405, headers: { Allow: "GET, HEAD", "Content-Type": "text/plain; charset=utf-8" } }));
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    if (request.method !== "GET" && request.method !== "HEAD") return methodNotAllowed();

    let response;
    if (url.pathname === "/" || url.pathname === "/index.html") {
      response = text(htmlPage(), "text/html; charset=utf-8");
    } else if (url.pathname === "/app.css") {
      response = text(CSS, "text/css; charset=utf-8", "public, max-age=300");
    } else if (url.pathname === "/app.js") {
      response = text(CLIENT_JS, "text/javascript; charset=utf-8", "public, max-age=300");
    } else if (url.pathname === "/qr.js") {
      response = text(QR_SOURCE, "text/javascript; charset=utf-8", "public, max-age=300");
    } else if (url.pathname === "/favicon.svg") {
      response = text(FAVICON, "image/svg+xml; charset=utf-8", "public, max-age=86400");
    } else if (url.pathname === "/api/catalog") {
      response = json(catalogPayload());
    } else if (url.pathname === "/health") {
      response = json({ ok: true, app: "roku-ready" });
    } else {
      response = notFound();
    }

    if (request.method === "HEAD") {
      return withHeaders(new Response(null, { status: response.status, headers: response.headers }));
    }
    return response;
  },
};
