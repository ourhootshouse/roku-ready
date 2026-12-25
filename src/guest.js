const MAX_NAME = 48;
const MAX_CHECKOUT = 80;
const MAX_APPS = 16;
const APP_ID_RE = /^[a-z0-9][a-z0-9_-]{0,63}$/;

export function sanitizeGuestCard(input = {}) {
  const name = String(input.name || "")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, MAX_NAME);
  const checkout = String(input.checkout || "")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, MAX_CHECKOUT);
  const rawApps = Array.isArray(input.apps)
    ? input.apps
    : String(input.apps || "")
        .split(",")
        .map((id) => id.trim())
        .filter(Boolean);
  const apps = [];
  for (const id of rawApps) {
    const clean = String(id).toLowerCase();
    if (APP_ID_RE.test(clean) && !apps.includes(clean)) apps.push(clean);
    if (apps.length >= MAX_APPS) break;
  }
  return { name, checkout, apps };
}

export function encodeGuestParams(card) {
  const clean = sanitizeGuestCard(card);
  const params = new URLSearchParams();
  params.set("guest", "1");
  if (clean.name) params.set("n", clean.name);
  if (clean.checkout) params.set("c", clean.checkout);
  if (clean.apps.length) params.set("a", clean.apps.join("."));
  return params;
}

export function encodeGuestUrl(origin, card) {
  const base = String(origin || "").replace(/\/$/, "") || "https://roku-ready.ourhootshouse.workers.dev";
  return `${base}/?${encodeGuestParams(card).toString()}`;
}

export function decodeGuestParams(search) {
  const params = search instanceof URLSearchParams ? search : new URLSearchParams(String(search || "").replace(/^[?#]/, ""));
  if (params.get("guest") !== "1") return null;
  const apps = String(params.get("a") || "")
    .split(/[.,]/)
    .map((id) => id.trim())
    .filter(Boolean);
  const card = sanitizeGuestCard({
    name: params.get("n") || "",
    checkout: params.get("c") || "",
    apps,
  });
  if (!card.name && !card.apps.length) return null;
  return card;
}

export function decodeGuestUrl(urlLike) {
  try {
    const url = new URL(urlLike, "https://roku-ready.ourhootshouse.workers.dev");
    return decodeGuestParams(url.searchParams) || decodeGuestParams(url.hash);
  } catch {
    return decodeGuestParams(urlLike);
  }
}

export function isGuestRequest(url) {
  return url.searchParams.get("guest") === "1" || url.hash.includes("guest=1");
}
