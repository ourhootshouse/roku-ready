import { describe, it } from "node:test";
import assert from "node:assert/strict";
import { APPS, PRESETS, isHttpsUrl } from "../src/catalog.js";

const REQUIRED = {
  disneyplus: "https://www.disneyplus.com/begin",
  netflix: "https://www.netflix.com/tv2",
  max: "https://www.max.com/signin",
  hulu: "https://www.hulu.com/activate",
  prime: "https://www.amazon.com/mytv",
  appletv: "https://activate.apple.com/",
  peacock: "https://www.peacocktv.com/tv",
  paramount: "https://www.paramountplus.com/roku",
  youtube: "https://www.youtube.com/activate",
  espn: "https://www.espn.com/activate",
  spotify: "https://www.spotify.com/pair",
  pbskids: "https://www.pbs.org/tv/",
  youtubekids: "https://www.youtube.com/activate",
  tubi: "https://tubitv.com/activate",
  pluto: "https://pluto.tv/activate",
};

describe("activation URL catalog", () => {
  it("includes every required streaming app with an official https URL", () => {
    const byId = Object.fromEntries(APPS.map((app) => [app.id, app]));
    for (const [id, url] of Object.entries(REQUIRED)) {
      assert.ok(byId[id], `missing ${id}`);
      assert.equal(byId[id].url, url);
      assert.equal(isHttpsUrl(byId[id].url), true);
      const host = new URL(byId[id].url).hostname.replace(/^www\./, "");
      assert.ok(byId[id].domains.some((domain) => host === domain || host.endsWith(`.${domain}`)));
      assert.ok(byId[id].hint.length > 12);
    }
  });

  it("defines the three household presets with known app ids", () => {
    const ids = new Set(APPS.map((app) => app.id));
    const main = PRESETS.find((preset) => preset.id === "main");
    const kids = PRESETS.find((preset) => preset.id === "kids");
    const guest = PRESETS.find((preset) => preset.id === "guest");
    assert.deepEqual(main.appIds, [
      "disneyplus",
      "netflix",
      "max",
      "hulu",
      "prime",
      "appletv",
      "peacock",
      "paramount",
      "youtube",
      "espn",
      "spotify",
    ]);
    assert.deepEqual(kids.appIds, ["disneyplus", "pbskids", "youtubekids", "netflix", "appletv"]);
    assert.equal(guest.guestMode, true);
    for (const preset of PRESETS) {
      for (const appId of preset.appIds) assert.ok(ids.has(appId), `${preset.id} references ${appId}`);
    }
  });
});
