# Roku Ready

Phone-guided Roku TV setup companion for families and Airbnb hosts.

Roku Ready helps you name a TV, pick a household preset, and sign in to streaming apps from your phone. It never asks for, collects, or stores streaming passwords or session cookies. Each sign-in opens the service’s official TV activation page so Apple Passwords / Face ID or Google Password Manager can autofill safely.

## Features

- Household presets for **Main TV**, **Kids' Room**, and **Guest / Airbnb**
- Custom presets, app toggles, and custom streaming apps
- Guided 2-minute setup wizard with a Sign-In Relay checklist
- **My TVs** dashboard with per-app progress in `localStorage`
- Shareable guest welcome links and an inline SVG QR code
- Zero runtime npm dependencies, deployable as a single Cloudflare Worker

## Local setup

```bash
npm test
npm run sync
npm run dev
```

If you edit `src/client.js` or `src/qr.js`, run `npm run sync` so the Worker serves the updated browser bundles.

Then open [http://127.0.0.1:8787](http://127.0.0.1:8787).

`npm run dev` uses a tiny Node server that calls the same Worker `fetch` handler. You can also run Wrangler locally:

```bash
npx wrangler dev
```

## Deploy to Cloudflare Workers

This project is meant to run at `ourhootshouse.workers.dev` as the `roku-ready` Worker.

1. Install Wrangler if needed: `npm install -D wrangler`
2. Log in: `npx wrangler login`
3. Deploy:

```bash
npx wrangler deploy
```

Wrangler reads `wrangler.toml`:

- `name = "roku-ready"`
- `main = "src/index.js"`
- `compatibility_date = "2026-12-25"`

After deploy, the Worker is available at `https://roku-ready.<your-subdomain>.workers.dev`. If the account subdomain is `ourhootshouse`, that is `https://roku-ready.ourhootshouse.workers.dev`.

You can also upload the Worker with the Cloudflare Workers API. The runtime bundle is a compact ES module with no runtime npm packages.

## Privacy model

- No accounts, passwords, or cookies are collected by Roku Ready
- TV names, presets, and checklist progress stay in the browser’s `localStorage`
- Guest welcome cards are encoded in the share URL itself
- Activation buttons open official https pages with `rel="noopener noreferrer"`
- Worker responses send CSP, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, and `X-Frame-Options: DENY`

## Tests

```bash
npm test
```

The Node test runner covers Worker routing, security headers, HTML rendering, the activation URL catalog, and guest link encoding/decoding.

## Native iOS app

`ios/` is a zero-dependency SwiftUI app (iOS 17+) that finds Roku TVs on the same Wi-Fi and walks through app sign-in in three screens. It talks to Roku ECP on port `8060` and never stores streaming passwords. On the App Lineup screen, a quiet **Copy lineup from another TV** helper can match a second Roku’s saved or live apps when you need it.

### Run in Xcode

1. Open `ios/RokuReady.xcodeproj`.
2. Choose an iPhone simulator or a plugged-in iPhone.
3. Run the **RokuReady** scheme.

On a physical iPhone, allow **Local Network** when iOS asks. The phone and Roku must share the same Wi-Fi. If a TV does not appear, use **Enter TV IP manually**.

To regenerate the Xcode project after editing `ios/project.yml`:

```bash
cd ios
xcodegen generate
```

### Test the iOS app

```bash
xcodebuild test \
  -project ios/RokuReady.xcodeproj \
  -scheme RokuReady \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

Unit tests cover Roku XML parsing, `/24` subnet scanning, ECP URL construction, activation-catalog matching, lineup copy/diff logic, and cached installed-app persistence.

### TestFlight

1. In Xcode, set your Team on the **RokuReady** target (`com.ourhootshouse.rokuready`).
2. Product → Archive.
3. Distribute App → App Store Connect → Upload.
4. In App Store Connect, add the build to TestFlight and invite testers.

The app uses `NSLocalNetworkUsageDescription` and `NSAllowsLocalNetworking` so it can reach Roku TVs over HTTP on the local Wi-Fi. It does not use Apple’s multicast networking entitlement.
