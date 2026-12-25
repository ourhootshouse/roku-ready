export const CSS = `
:root {
  --bg: #09070f;
  --bg-2: #120c1c;
  --card: #1a1328;
  --card-2: #231833;
  --line: rgba(232, 220, 255, 0.12);
  --text: #f7f2ff;
  --muted: #cbbfe0;
  --accent: #8b5cf6;
  --accent-2: #c4b5fd;
  --accent-deep: #6d28d9;
  --ok: #34d399;
  --warn: #fbbf24;
  --danger: #fb7185;
  --shadow: 0 18px 50px rgba(0, 0, 0, 0.35);
  --radius: 22px;
  --tap: 52px;
  font-family: "Avenir Next", "Segoe UI", system-ui, sans-serif;
}
* { box-sizing: border-box; }
html, body { margin: 0; min-height: 100%; background: var(--bg); color: var(--text); }
body {
  background:
    radial-gradient(1200px 500px at 10% -10%, rgba(139, 92, 246, 0.28), transparent 55%),
    radial-gradient(900px 400px at 110% 0%, rgba(76, 29, 149, 0.35), transparent 50%),
    var(--bg);
}
button, input, textarea, select { font: inherit; }
a { color: var(--accent-2); }
img, svg { max-width: 100%; }
.skip {
  position: absolute; left: -999px; top: 8px;
}
.skip:focus { left: 8px; background: #fff; color: #111; padding: 8px 12px; border-radius: 8px; z-index: 20; }
.app {
  width: min(720px, 100%);
  margin: 0 auto;
  padding: 18px 16px 108px;
}
.topbar {
  display: flex; align-items: center; justify-content: space-between; gap: 12px;
  margin-bottom: 18px;
}
.brand {
  display: flex; align-items: center; gap: 10px; text-decoration: none; color: inherit;
}
.logo {
  width: 40px; height: 40px; border-radius: 14px;
  background: linear-gradient(160deg, #a78bfa, #6d28d9);
  display: grid; place-items: center; box-shadow: 0 8px 20px rgba(109, 40, 217, 0.4);
}
.logo svg { width: 22px; height: 22px; }
.brand strong { display: block; font-size: 1.05rem; letter-spacing: 0.01em; }
.brand span { display: block; color: var(--muted); font-size: 0.78rem; }
.hero, .card, .tv-card, .preset, .app-card, .privacy, .guest-hero {
  background: linear-gradient(180deg, rgba(255,255,255,0.04), transparent 40%), var(--card);
  border: 1px solid var(--line);
  border-radius: var(--radius);
  box-shadow: var(--shadow);
}
.card, .preset, .tv-card, .app-card, .guest-hero { padding: 16px; }
.hero { padding: 22px 20px 20px; margin-bottom: 16px; }
.hero h1 { margin: 0 0 8px; font-size: clamp(1.7rem, 6vw, 2.3rem); line-height: 1.15; }
.hero p, .muted, .hint { color: var(--muted); }
.hero p { margin: 0 0 16px; font-size: 1.02rem; }
.privacy { padding: 14px 16px; margin: 14px 0 18px; }
.privacy strong { color: var(--accent-2); }
.row { display: flex; gap: 10px; flex-wrap: wrap; }
.stack { display: grid; gap: 12px; }
.btn, .chip, .icon-btn {
  min-height: var(--tap);
  border: 0; border-radius: 16px; cursor: pointer;
  display: inline-flex; align-items: center; justify-content: center; gap: 8px;
  text-decoration: none; font-weight: 700;
}
.btn { padding: 0 18px; width: 100%; }
.btn.primary { background: linear-gradient(180deg, #9f75ff, #7c3aed); color: white; }
.btn.secondary { background: var(--card-2); color: var(--text); border: 1px solid var(--line); }
.btn.ghost { background: transparent; color: var(--accent-2); border: 1px solid var(--line); }
.btn.ok { background: #065f46; color: #ecfdf5; }
.btn.danger { background: #4c0519; color: #ffe4e6; }
.btn:disabled { opacity: 0.5; cursor: not-allowed; }
.btn.small { min-height: 44px; width: auto; padding: 0 14px; font-size: 0.95rem; }
.grid-2 { display: grid; gap: 12px; }
.preset { text-align: left; width: 100%; color: inherit; }
.preset.active, .tv-card.active { outline: 2px solid var(--accent); }
.preset h3, .tv-card h3, .app-card h3, .section h2 { margin: 0 0 6px; }
.kicker {
  color: var(--accent-2); font-size: 0.78rem; font-weight: 800;
  letter-spacing: 0.08em; text-transform: uppercase;
}
.section { margin: 22px 0; }
.section h2 { font-size: 1.15rem; }
label { display: grid; gap: 6px; font-weight: 700; }
input, textarea {
  width: 100%; min-height: var(--tap); border-radius: 14px;
  border: 1px solid var(--line); background: #100b18; color: var(--text);
  padding: 12px 14px;
}
textarea { min-height: 88px; resize: vertical; }
.progress {
  height: 10px; background: #2a203c; border-radius: 99px; overflow: hidden; margin: 8px 0 14px;
}
.progress > span { display: block; height: 100%; width: 0; background: linear-gradient(90deg, #8b5cf6, #34d399); }
.steps { display: flex; gap: 8px; margin-bottom: 14px; }
.steps b {
  flex: 1; text-align: center; padding: 8px 6px; border-radius: 12px;
  background: #1a1328; color: var(--muted); font-size: 0.8rem;
}
.steps b.on { background: #3b2463; color: white; }
.app-head { display: flex; align-items: center; gap: 12px; }
.badge {
  width: 46px; height: 46px; border-radius: 14px; display: grid; place-items: center;
  font-weight: 800; color: white; flex: none;
}
.status {
  margin-left: auto; font-size: 0.78rem; font-weight: 800; letter-spacing: 0.04em;
  text-transform: uppercase; color: var(--muted);
}
.status.done { color: var(--ok); }
.status.skipped { color: var(--warn); }
.toggle {
  display: flex; align-items: center; justify-content: space-between; gap: 12px;
  padding: 12px 0; border-bottom: 1px solid var(--line);
}
.toggle:last-child { border-bottom: 0; }
.switch {
  width: 58px; height: 44px; border-radius: 99px; background: #3f3358; position: relative; flex: none;
  border: 0; padding: 0;
}
.switch.on { background: var(--accent); }
.switch i {
  position: absolute; top: 6px; left: 6px; width: 32px; height: 32px; border-radius: 50%;
  background: white; transition: transform 0.18s ease;
}
.switch.on i { transform: translateX(14px); }
.nav {
  position: fixed; left: 0; right: 0; bottom: 0;
  padding: 10px 12px calc(10px + env(safe-area-inset-bottom));
  background: rgba(9, 7, 15, 0.92); backdrop-filter: blur(16px);
  border-top: 1px solid var(--line);
}
.nav-inner {
  width: min(720px, 100%); margin: 0 auto; display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px;
}
.nav button {
  min-height: 52px; border: 0; border-radius: 14px; background: transparent; color: var(--muted); font-weight: 700;
}
.nav button.on { background: #2a1b45; color: white; }
.qr-wrap {
  background: white; border-radius: 18px; padding: 14px; display: grid; place-items: center;
}
.qr-wrap svg { width: min(280px, 100%); height: auto; }
.guest-hero { padding: 20px; }
.guest-hero h1 { margin: 6px 0 8px; }
.note {
  padding: 12px 14px; border-radius: 14px; background: #211833; color: var(--muted);
}
.footer-actions {
  display: grid; gap: 8px; margin-top: 16px;
}
.break { overflow-wrap: anywhere; word-break: break-word; }
.mt { margin-top: 10px; }
.badge { background: var(--accent-deep); }
.empty { padding: 22px; text-align: center; color: var(--muted); }
.sr { position: absolute; width: 1px; height: 1px; overflow: hidden; clip: rect(0 0 0 0); }
@media (min-width: 700px) {
  .grid-2 { grid-template-columns: 1fr 1fr; }
  .btn { width: auto; }
  .hero .btn, .footer-actions .btn, .app-card .btn { width: 100%; }
}
@media print {
  body { background: white; color: black; }
  .nav, .topbar, .no-print { display: none !important; }
  .app { padding: 0; }
  .card, .guest-hero, .qr-wrap { box-shadow: none; }
}
`;
