import { readFileSync, writeFileSync } from "node:fs";

function exportSource(srcPath, destPath, exportName) {
  const src = readFileSync(srcPath, "utf8");
  const escaped = src.replace(/\\/g, "\\\\").replace(/`/g, "\\`").replace(/\$\{/g, "\\${");
  writeFileSync(destPath, `export const ${exportName} = \`${escaped}\`;\n`);
}

const qr = readFileSync(new URL("../src/qr.js", import.meta.url), "utf8")
  .replace("export function qrMatrix", "function qrMatrix")
  .replace("export function qrSvg", "function qrSvg");
writeFileSync(new URL("../src/qr-browser.js", import.meta.url), qr);
exportSource(new URL("../src/client.js", import.meta.url), new URL("../src/client-src.js", import.meta.url), "CLIENT_JS");
exportSource(new URL("../src/qr-browser.js", import.meta.url), new URL("../src/qr-src.js", import.meta.url), "QR_SOURCE");
console.log("Synced client-src.js and qr-src.js");
