import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { decodeGuestUrl, encodeGuestUrl, sanitizeGuestCard } from "../src/guest.js";
import { qrMatrix, qrSvg } from "../src/qr.js";

describe("guest link encoding", () => {
  it("round-trips a shareable guest welcome URL", () => {
    const card = {
      name: "The Hoot House",
      checkout: "Checkout Sunday at 11am",
      apps: ["netflix", "disneyplus", "hulu", "prime"],
    };
    const url = encodeGuestUrl("https://roku-ready.ourhootshouse.workers.dev", card);
    assert.match(url, /\?guest=1/);
    assert.match(url, /n=The(\+|%20)Hoot(\+|%20)House/);
    const decoded = decodeGuestUrl(url);
    assert.deepEqual(decoded, sanitizeGuestCard(card));
  });

  it("reads guest cards from hash params and rejects incomplete links", () => {
    const decoded = decodeGuestUrl("https://example.com/#guest=1&n=Cabin&a=netflix.hulu");
    assert.equal(decoded.name, "Cabin");
    assert.deepEqual(decoded.apps, ["netflix", "hulu"]);
    assert.equal(decodeGuestUrl("https://example.com/?n=Cabin"), null);
  });

  it("strips unsafe or oversized guest fields", () => {
    const clean = sanitizeGuestCard({
      name: "  Lake   House  ",
      checkout: "x".repeat(200),
      apps: ["Netflix", "not a valid id", "hulu", "hulu"],
    });
    assert.equal(clean.name, "Lake House");
    assert.equal(clean.checkout.length, 80);
    assert.deepEqual(clean.apps, ["netflix", "hulu"]);
  });
});

describe("client-side QR generation", () => {
  it("builds an SVG QR with finder patterns for a guest URL", () => {
    const url = encodeGuestUrl("https://roku-ready.ourhootshouse.workers.dev", {
      name: "Lake House",
      checkout: "",
      apps: ["netflix", "disneyplus"],
    });
    const matrix = qrMatrix(url);
    const n = matrix.length;
    assert.equal(matrix[0][0], true);
    assert.equal(matrix[0][n - 1], true);
    assert.equal(matrix[n - 1][0], true);
    assert.equal(matrix[3][3], true);
    const svg = qrSvg(url);
    assert.match(svg, /^<svg /);
    assert.match(svg, /QR code/);
    assert.doesNotMatch(svg, /https?:\/\/api\./);
  });
});
